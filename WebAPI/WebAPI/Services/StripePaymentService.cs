using Microsoft.Extensions.Configuration;
using Stripe;
using Stripe.Checkout;
using WebAPI.Models;
using WebAPI.Repositories;

namespace WebAPI.Services.Payments
{
    public class StripePaymentService: IPaymentService
    {
        private readonly IConfiguration _config;
        private readonly IVipPlanRepository _planRepo;
        private readonly SessionService _sessionService;

        public StripePaymentService(IConfiguration config, IVipPlanRepository planRepo, SessionService? sessionService = null)
        {
            _config = config;
            _planRepo = planRepo;
            _sessionService = sessionService ?? new SessionService(); // default to real one
        }

        public string CreateVipCheckoutSession(int planId, int userId)
        {
            var plan = _planRepo.GetById(planId)
                ?? throw new InvalidOperationException($"VIP plan {planId} not found.");

            // Validate Stripe configuration
            var secretKey = _config["Stripe:SecretKey"];
            if (string.IsNullOrEmpty(secretKey) || secretKey == "YOUR_STRIPE_SECRET_KEY")
            {
                throw new InvalidOperationException(
                    "Stripe SecretKey is not configured. Please set 'Stripe:SecretKey' in appsettings.json with your actual Stripe secret key.");
            }

            // Validate key format (must start with sk_test_ or sk_live_)
            if (!secretKey.StartsWith("sk_test_") && !secretKey.StartsWith("sk_live_"))
            {
                throw new InvalidOperationException(
                    $"Invalid Stripe SecretKey format. Secret Key must start with 'sk_test_' (for test) or 'sk_live_' (for production). " +
                    $"Your key starts with '{secretKey.Substring(0, Math.Min(3, secretKey.Length))}...'. " +
                    $"Please get your Secret Key from: https://dashboard.stripe.com/test/apikeys (for test) or https://dashboard.stripe.com/apikeys (for live)");
            }

            // Ensure Stripe API key is set before making API calls
            if (string.IsNullOrEmpty(StripeConfiguration.ApiKey))
            {
                StripeConfiguration.ApiKey = secretKey;
            }

            var domain = _config["Stripe:Domain"];
            var successUrlBase = GetUrl("Stripe:SuccessUrl", "payment-success");
            // Stripe will automatically append ?session_id=xxx to the success URL
            var successUrl = successUrlBase.Contains("?") 
                ? $"{successUrlBase}&success=true" 
                : $"{successUrlBase}?success=true";
            var cancelUrlBase = GetUrl("Stripe:CancelUrl", "payment-cancel");
            var cancelUrl = cancelUrlBase.Contains("?") 
                ? $"{cancelUrlBase}&canceled=true" 
                : $"{cancelUrlBase}?canceled=true";

            if (string.IsNullOrEmpty(domain) || string.IsNullOrEmpty(successUrl) || string.IsNullOrEmpty(cancelUrl))
                throw new InvalidOperationException("Stripe URLs not configured correctly.");

            var currency = _config["Stripe:Currency"] ?? "usd";
            var unitAmount = IsZeroDecimalCurrency(currency)
                ? (long)plan.Price
                : (long)(plan.Price * 100);

            var options = new SessionCreateOptions
            {
                PaymentMethodTypes = new List<string> { "card" },
                LineItems = new List<SessionLineItemOptions>
                {
                    new()
                    {
                        PriceData = new SessionLineItemPriceDataOptions
                        {
                            Currency = currency,
                            UnitAmount = unitAmount,
                            ProductData = new SessionLineItemPriceDataProductDataOptions
                            {
                                Name = plan.PlanName ?? $"VIP Plan {planId}"
                            }
                        },
                        Quantity = 1
                    }
                },
                Mode = "payment",
                SuccessUrl = successUrl,
                CancelUrl = cancelUrl,
                Metadata = new Dictionary<string, string>
                {
                    { "userId", userId.ToString() },
                    { "planId", planId.ToString() }
                }
            };

            try
            {
                var session = _sessionService.Create(options);
                if (session == null || string.IsNullOrEmpty(session.Url))
                {
                    throw new InvalidOperationException("Stripe checkout session creation failed: No session URL returned.");
                }
                return session.Url;
            }
            catch (StripeException ex)
            {
                Console.WriteLine($"[StripePayment] Stripe API error: {ex.Message}");
                Console.WriteLine($"[StripePayment] Error type: {ex.StripeError?.Type}, Code: {ex.StripeError?.Code}");
                throw new InvalidOperationException(
                    $"Failed to create Stripe checkout session: {ex.Message}. " +
                    $"Please check your Stripe SecretKey configuration.", ex);
            }
            catch (Exception ex)
            {
                Console.WriteLine($"[StripePayment] Unexpected error: {ex.Message}");
                Console.WriteLine($"[StripePayment] Stack trace: {ex.StackTrace}");
                throw new InvalidOperationException(
                    $"An error occurred while creating checkout session: {ex.Message}. " +
                    $"Please check your Stripe configuration.", ex);
            }
        }

        private string GetUrl(string key, string fallbackPath)
        {
            var url = _config[key];
            if (!string.IsNullOrEmpty(url)) return url;

            var domain = _config["Stripe:Domain"];
            if (string.IsNullOrEmpty(domain))
            {
                throw new InvalidOperationException(
                    $"Stripe configuration missing. Please set 'Stripe:Domain' in appsettings.json. " +
                    $"Alternatively, set '{key}' directly. " +
                    $"Example: \"Stripe\": {{ \"Domain\": \"https://localhost:5173\" }}");
            }
            
            return $"{domain}/{fallbackPath}";
        }

        private static bool IsZeroDecimalCurrency(string currency)
        {
            return currency.ToLower() switch
            {
                "vnd" or "jpy" or "krw" or "clp" => true,
                _ => false
            };
        }
    }
}
