using Stripe;
using Stripe.Checkout;
using WebAPI.Models;
using WebAPI.Repositories;

namespace WebAPI.Services.Webhooks
{
    public sealed class StripeWebhookService : IStripeWebhookService
    {
        private readonly IUserRepository _userRepo;
        private readonly IVipPlanRepository _planRepo;
        private readonly ITransactionRepository _txnRepo;
        private static readonly HashSet<string> ZeroDecimalCurrencies = new(StringComparer.OrdinalIgnoreCase)
        {
            "bif","clp","djf","gnf","jpy","kmf","krw","mga","pyg","rwf",
            "ugx","vnd","vuv","xaf","xof","xpf"
        };
        public StripeWebhookService(IUserRepository userRepo, IVipPlanRepository planRepo, ITransactionRepository txnRepo)
        {
            _userRepo = userRepo;
            _planRepo = planRepo;
            _txnRepo = txnRepo;
        }
        public void ProcessWebhook(Event stripeEvent)
        {
            Console.WriteLine($"[StripeWebhook] Received event: {stripeEvent.Type}");
            var handler = stripeEvent.Type switch
            {
                "checkout.session.completed" => () => HandleCheckoutCompleted(stripeEvent),
                "payment_intent.canceled" => () => HandlePaymentCanceled(stripeEvent),
                "charge.refunded" => () => HandleChargeRefunded(stripeEvent),
                _ => (Action)(() => Console.WriteLine($"[StripeWebhook] Ignored event: {stripeEvent.Type}"))
            };
            handler();
        }
        private void HandleCheckoutCompleted(Event stripeEvent)
        {
            if (stripeEvent.Data.Object is not Session session) 
            {
                Console.WriteLine("[StripeWebhook] Invalid session object");
                return;
            }

            if (!TryGetInt(session.Metadata, "userId", out var userId) ||
                !TryGetInt(session.Metadata, "planId", out var planId))
            {
                var userIdStr = TryGetInt(session.Metadata, "userId", out var u) ? u.ToString() : "missing";
                var planIdStr = TryGetInt(session.Metadata, "planId", out var p) ? p.ToString() : "missing";
                Console.WriteLine($"[StripeWebhook] Missing metadata: userId={userIdStr}, planId={planIdStr}");
                return;
            }

            var user = _userRepo.GetById(userId);
            var plan = _planRepo.GetById(planId);
            if (user == null || plan == null)
            {
                Console.WriteLine($"[StripeWebhook] User or plan not found: userId={userId}, planId={planId}");
                return;
            }

            var currency = (session.Currency ?? "vnd").ToUpperInvariant();
            var amount = session.AmountTotal.HasValue
                ? (IsZeroDecimal(currency)
                    ? session.AmountTotal.Value
                    : session.AmountTotal.Value / 100m)
                : plan.Price;

            // Use session.Id as primary reference, fallback to PaymentIntentId if available
            var referenceId = session.PaymentIntentId ?? session.Id;
            if (string.IsNullOrEmpty(referenceId))
            {
                Console.WriteLine("[StripeWebhook] No reference ID found in session");
                return;
            }

            Console.WriteLine($"[StripeWebhook] Processing payment: referenceId={referenceId}, amount={amount}, currency={currency}");

            var txn = _txnRepo.GetByReference(referenceId);
            if (txn == null)
            {
                Console.WriteLine($"[StripeWebhook] Creating new transaction with referenceId={referenceId}");
                _txnRepo.Add(new Transaction
                {
                    UserId = user.UserId,
                    PlanId = plan.VipPlanId,
                    Amount = amount,
                    Currency = currency,
                    PaymentMethod = "Stripe",
                    ProviderTxnId = referenceId,
                    Purpose = "VIP",
                    Status = "PAID",
                    CreatedAt = DateTime.UtcNow
                });
            }
            else
            {
                Console.WriteLine($"[StripeWebhook] Updating existing transaction: {txn.TransactionId}");
                txn.Status = "PAID";
                txn.Amount = amount;
                txn.Currency = currency;
                if (string.IsNullOrEmpty(txn.ProviderTxnId))
                {
                    txn.ProviderTxnId = referenceId;
                }
                _txnRepo.Update(txn);
            }
            
            UpdateUserVip(user, plan.DurationDays);
            _userRepo.SaveChanges(); // Save user VIP status first
            _txnRepo.SaveChanges(); // Then save transaction
            Console.WriteLine($"[StripeWebhook] Transaction processed successfully for user {userId}, plan {planId}");
            Console.WriteLine($"[StripeWebhook] User {userId} VIP expires at: {user.VipExpireAt}");
        }
        private void HandlePaymentCanceled(Event stripeEvent)
        {
            if (stripeEvent.Data.Object is not PaymentIntent pi || string.IsNullOrEmpty(pi.Id))
            {
                Console.WriteLine("[StripeWebhook] Invalid PaymentIntent in canceled event");
                return;
            }

            Console.WriteLine($"[StripeWebhook] Payment canceled: PaymentIntentId={pi.Id}");
            var txn = _txnRepo.GetByReference(pi.Id);
            if (txn == null)
            {
                Console.WriteLine($"[StripeWebhook] Transaction not found for PaymentIntentId={pi.Id}");
                return;
            }
            
            txn.Status = "FAILED";
            _txnRepo.Update(txn);
            _txnRepo.SaveChanges();
            Console.WriteLine($"[StripeWebhook] Transaction {txn.TransactionId} marked as FAILED");
        }
        private void HandleChargeRefunded(Event stripeEvent)
        {
            if (stripeEvent.Data.Object is not Charge charge || string.IsNullOrEmpty(charge.PaymentIntentId))
            {
                Console.WriteLine("[StripeWebhook] Invalid Charge in refunded event");
                return;
            }

            Console.WriteLine($"[StripeWebhook] Charge refunded: PaymentIntentId={charge.PaymentIntentId}");
            var txn = _txnRepo.GetByReference(charge.PaymentIntentId);
            if (txn == null)
            {
                Console.WriteLine($"[StripeWebhook] Transaction not found for PaymentIntentId={charge.PaymentIntentId}");
                return;
            }
            
            txn.Status = "REFUNDED";
            _txnRepo.Update(txn);
            _txnRepo.SaveChanges();
            Console.WriteLine($"[StripeWebhook] Transaction {txn.TransactionId} marked as REFUNDED");
        }
        private void UpdateUserVip(User user, int duration)
        {
            var now = DateTime.UtcNow;
            user.VipExpireAt = user.VipExpireAt.HasValue && user.VipExpireAt.Value > now
                ? user.VipExpireAt.Value.AddDays(duration)
                : now.AddDays(duration);
            _userRepo.Update(user);
        }
        private static bool TryGetInt(IReadOnlyDictionary<string, string> meta, string key, out int value)
        {
            value = 0;
            if (meta == null) return false;
            if (!meta.TryGetValue(key, out var s)) return false;
            return int.TryParse(s, out value);
        }
        private static bool IsZeroDecimal(string currency)
            => ZeroDecimalCurrencies.Contains(currency);

        public bool VerifyPayment(string sessionId)
        {
            try
            {
                Console.WriteLine($"[VerifyPayment] Starting verification for session: {sessionId}");
                var sessionService = new SessionService();
                var session = sessionService.Get(sessionId);

                if (session == null)
                {
                    Console.WriteLine($"[VerifyPayment] Session {sessionId} not found");
                    return false;
                }

                Console.WriteLine($"[VerifyPayment] Session found. PaymentStatus: {session.PaymentStatus}, Mode: {session.Mode}");

                if (session.PaymentStatus != "paid")
                {
                    Console.WriteLine($"[VerifyPayment] Session {sessionId} payment status is not 'paid': {session.PaymentStatus}");
                    return false;
                }

                // Check if already processed
                var referenceId = session.PaymentIntentId ?? session.Id;
                var existingTxn = _txnRepo.GetByReference(referenceId);
                if (existingTxn != null && existingTxn.Status == "PAID")
                {
                    Console.WriteLine($"[VerifyPayment] Transaction already processed: {existingTxn.TransactionId}");
                    // Still update VIP status in case it wasn't updated
                    if (TryGetInt(session.Metadata, "userId", out var userId) && 
                        TryGetInt(session.Metadata, "planId", out var planId))
                    {
                        var user = _userRepo.GetById(userId);
                        var plan = _planRepo.GetById(planId);
                        if (user != null && plan != null)
                        {
                            UpdateUserVip(user, plan.DurationDays);
                            _userRepo.SaveChanges();
                            Console.WriteLine($"[VerifyPayment] VIP status updated for user {userId}");
                        }
                    }
                    return true;
                }

                // Create a fake event to reuse HandleCheckoutCompleted logic
                var fakeEvent = new Event
                {
                    Type = "checkout.session.completed",
                    Data = new EventData { Object = session }
                };

                HandleCheckoutCompleted(fakeEvent);
                Console.WriteLine($"[VerifyPayment] Payment verified and processed successfully");
                return true;
            }
            catch (StripeException ex)
            {
                Console.WriteLine($"[VerifyPayment] Stripe error: {ex.Message}");
                Console.WriteLine($"[VerifyPayment] Stripe error type: {ex.StripeError?.Type}, Code: {ex.StripeError?.Code}");
                return false;
            }
            catch (Exception ex)
            {
                Console.WriteLine($"[VerifyPayment] Error verifying payment: {ex.Message}");
                Console.WriteLine($"[VerifyPayment] Stack trace: {ex.StackTrace}");
                return false;
            }
        }

        public bool VerifyPaymentByUserId(int userId)
        {
            try
            {
                Console.WriteLine($"[VerifyPaymentByUserId] Starting verification for user: {userId}");
                
                // List recent checkout sessions for this user (last 10 minutes)
                var sessionService = new SessionService();
                var listOptions = new SessionListOptions
                {
                    Limit = 50, // Get more sessions to find the right one
                    Created = new DateRangeOptions
                    {
                        GreaterThanOrEqual = DateTime.UtcNow.AddMinutes(-10)
                    }
                };

                var sessions = sessionService.List(listOptions);
                
                Console.WriteLine($"[VerifyPaymentByUserId] Found {sessions.Data.Count} recent sessions");

                // Find sessions with matching userId in metadata and payment_status = "paid"
                foreach (var session in sessions.Data)
                {
                    if (session.PaymentStatus != "paid") continue;
                    
                    if (!TryGetInt(session.Metadata, "userId", out var metaUserId) || metaUserId != userId)
                        continue;

                    Console.WriteLine($"[VerifyPaymentByUserId] Found paid session {session.Id} for user {userId}");
                    
                    // Check if already processed
                    var referenceId = session.PaymentIntentId ?? session.Id;
                    var existingTxn = _txnRepo.GetByReference(referenceId);
                    if (existingTxn != null && existingTxn.Status == "PAID")
                    {
                        Console.WriteLine($"[VerifyPaymentByUserId] Session {session.Id} already processed");
                        // Still update VIP status in case it wasn't updated
                        if (TryGetInt(session.Metadata, "planId", out var planId))
                        {
                            var user = _userRepo.GetById(userId);
                            var plan = _planRepo.GetById(planId);
                            if (user != null && plan != null)
                            {
                                UpdateUserVip(user, plan.DurationDays);
                                _userRepo.SaveChanges();
                                Console.WriteLine($"[VerifyPaymentByUserId] VIP status updated for user {userId}");
                                return true;
                            }
                        }
                        continue;
                    }

                    // Process this session
                    var fakeEvent = new Event
                    {
                        Type = "checkout.session.completed",
                        Data = new EventData { Object = session }
                    };

                    HandleCheckoutCompleted(fakeEvent);
                    Console.WriteLine($"[VerifyPaymentByUserId] Payment verified and processed successfully for user {userId}");
                    return true;
                }

                Console.WriteLine($"[VerifyPaymentByUserId] No unprocessed paid sessions found for user {userId}");
                return false;
            }
            catch (StripeException ex)
            {
                Console.WriteLine($"[VerifyPaymentByUserId] Stripe error: {ex.Message}");
                Console.WriteLine($"[VerifyPaymentByUserId] Stripe error type: {ex.StripeError?.Type}, Code: {ex.StripeError?.Code}");
                return false;
            }
            catch (Exception ex)
            {
                Console.WriteLine($"[VerifyPaymentByUserId] Error: {ex.Message}");
                Console.WriteLine($"[VerifyPaymentByUserId] Stack trace: {ex.StackTrace}");
                return false;
            }
        }
    }
}
