using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;
using WebAPI.Services;
using WebAPI.Services.Webhooks;

namespace WebAPI.Controllers
{
    [ApiController]
    [Route("api/vip")]
    [AllowAnonymous]
    public sealed class VipPaymentController : ControllerBase
    {
        private readonly IPaymentService _paymentService;
        private readonly IStripeWebhookService _webhookService;

        public VipPaymentController(IPaymentService paymentService, IStripeWebhookService webhookService)
        {
            _paymentService = paymentService;
            _webhookService = webhookService;
        }

        public sealed class CreateVipCheckoutRequest
        {
            public int PlanId { get; set; }
            // Nếu chưa có JWT/Identity, cho phép truyền tạm UserId để test
            public int? UserId { get; set; }
        }

        public sealed class CreateVipCheckoutResponse
        {
            public string SessionUrl { get; set; } = string.Empty;
        }

        [HttpPost("pay")]
        public ActionResult<CreateVipCheckoutResponse> CreateVipCheckout([FromBody] CreateVipCheckoutRequest req)
        {
            if (!ModelState.IsValid)
            {
                var errors = ModelState.Values
                    .SelectMany(v => v.Errors)
                    .Select(e => e.ErrorMessage)
                    .ToList();
                return BadRequest(new { message = string.Join(" ", errors), errors = errors });
            }

            try
            {
                // Lấy userId từ Session (ưu tiên), sau đó từ Claims, cuối cùng từ request body
                int? userId = HttpContext.Session.GetInt32("UserId");
                
                if (userId is null)
                {
                    var claimId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
                    if (int.TryParse(claimId, out var parsed)) userId = parsed;
                }
                
                if (userId is null && req.UserId is not null) userId = req.UserId;

                if (userId is null)
                    return BadRequest(new { message = "UserId is required. Please log in first." });

                if (req.PlanId <= 0)
                    return BadRequest(new { message = "Invalid plan id." });

                // Gọi service xử lý đồng bộ
                var sessionUrl = _paymentService.CreateVipCheckoutSession(req.PlanId, userId.Value);

                if (string.IsNullOrEmpty(sessionUrl))
                    return StatusCode(500, new { message = "Failed to create checkout session. Please try again." });

                return Ok(new CreateVipCheckoutResponse { SessionUrl = sessionUrl });
            }
            catch (InvalidOperationException ex)
            {
                Console.WriteLine($"[VipPayment] InvalidOperationException: {ex.Message}");
                return BadRequest(new { message = ex.Message });
            }
            catch (Exception ex)
            {
                Console.WriteLine($"[VipPayment] Exception: {ex.Message}");
                Console.WriteLine($"[VipPayment] StackTrace: {ex.StackTrace}");
                return StatusCode(500, new { message = "An error occurred while processing your request. Please try again." });
            }
        }

        [HttpPost("verify")]
        public IActionResult VerifyPayment([FromBody] VerifyPaymentRequest req)
        {
            // Get userId from session
            int? userId = HttpContext.Session.GetInt32("UserId");
            if (userId is null)
            {
                var claimId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
                if (claimId != null && int.TryParse(claimId, out var parsed)) userId = parsed;
            }

            // If sessionId provided, verify by sessionId
            if (!string.IsNullOrEmpty(req.SessionId))
            {
                Console.WriteLine($"[VipPayment] Verify: Starting verification for session {req.SessionId}");
                try
                {
                    var success = _webhookService.VerifyPayment(req.SessionId);
                    if (success)
                    {
                        Console.WriteLine($"[VipPayment] Verify: Payment verified successfully for session {req.SessionId}");
                        return Ok(new { message = "Payment verified successfully.", success = true });
                    }
                    else
                    {
                        Console.WriteLine($"[VipPayment] Verify: Payment verification failed for session {req.SessionId}");
                        // Fallback: try to verify by userId if available
                        if (userId.HasValue)
                        {
                            Console.WriteLine($"[VipPayment] Verify: Trying fallback verification by userId {userId.Value}");
                            var fallbackSuccess = _webhookService.VerifyPaymentByUserId(userId.Value);
                            if (fallbackSuccess)
                            {
                                return Ok(new { message = "Payment verified successfully (via userId).", success = true });
                            }
                        }
                        return BadRequest(new { message = "Payment verification failed. Session may not be paid or already processed.", success = false });
                    }
                }
                catch (Exception ex)
                {
                    Console.WriteLine($"[VipPayment] Verify error: {ex.Message}");
                    Console.WriteLine($"[VipPayment] Verify stack trace: {ex.StackTrace}");
                    return StatusCode(500, new { message = $"An error occurred while verifying payment: {ex.Message}", success = false });
                }
            }

            // If no sessionId but userId available, verify by userId
            if (userId.HasValue)
            {
                Console.WriteLine($"[VipPayment] Verify: No sessionId provided, verifying by userId {userId.Value}");
                try
                {
                    var success = _webhookService.VerifyPaymentByUserId(userId.Value);
                    if (success)
                    {
                        Console.WriteLine($"[VipPayment] Verify: Payment verified successfully for user {userId.Value}");
                        return Ok(new { message = "Payment verified successfully.", success = true });
                    }
                    else
                    {
                        Console.WriteLine($"[VipPayment] Verify: No unprocessed payment found for user {userId.Value}");
                        return BadRequest(new { message = "No unprocessed payment found. Payment may already be processed or not completed yet.", success = false });
                    }
                }
                catch (Exception ex)
                {
                    Console.WriteLine($"[VipPayment] Verify error: {ex.Message}");
                    Console.WriteLine($"[VipPayment] Verify stack trace: {ex.StackTrace}");
                    return StatusCode(500, new { message = $"An error occurred while verifying payment: {ex.Message}", success = false });
                }
            }

            Console.WriteLine("[VipPayment] Verify: Neither sessionId nor userId available");
            return BadRequest(new { message = "SessionId or valid user session is required." });
        }

        public sealed class VerifyPaymentRequest
        {
            public string SessionId { get; set; } = string.Empty;
        }
    }
}
