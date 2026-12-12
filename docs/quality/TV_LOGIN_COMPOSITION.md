# Animation-led TV sign-in — 27 October 2026

Owner rejects the instruction-heavy QR composition. The GIF already communicates scanning; repeating it in numbered prose, a caption and a large heading competed with the working activation QR.

The new screen has a compact Sign in header, a large edge-blended animation on the left, and one operational QR/code card on the right. The activation code sits inside the same white card as the QR, with dark digits and a small TV code label. Refresh is a compact remote action below it. Phone-number sign-in and the manual activation address sit in a quiet footer. No numbered scan instructions, repeated camera caption, faux connection status, competing blue glow or decorative frames. Accessibility retains the activation sequence without adding visible prose.

Existing GIF/still assets are reused; this change creates no decoder or new video dependency. Reduced motion uses the static frame. The existing activation URL, TV code, refresh/polling callbacks and phone-number/OTP flow remain unchanged. The animation is illustrative; the single QrImageView is the actual activation link. No code-prefilled endpoint, automatic success state or backend route is fabricated.

QR size adjusts for large text while maintaining a white quiet zone; the code stays complete on one line. The body can scroll for accessibility, with Back and alternate sign-in remaining outside it. GitHub regressions/captures cover960x540/1280x720 at100%/150% text, one working QR, complete code placement, reduced copy, callback preservation and phone/Back navigation. Physical scan reliability, animation performance and live account activation remain owner acceptance.
