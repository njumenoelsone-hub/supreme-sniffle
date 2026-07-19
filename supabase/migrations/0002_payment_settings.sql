-- =====================================================================
-- 0002: Manual payment (Mobile Money) configuration
--
-- Stored in app_settings rather than hardcoded in the app so the admin
-- can update the receiving MoMo number/name from Settings (Module 11)
-- without shipping a new app release.
-- =====================================================================

insert into public.app_settings (key, value)
values (
  'manual_payment_details',
  '{
    "provider": "MTN MoMo",
    "momo_number": "671509146",
    "momo_name": "Marie France Tatiana Nyangono",
    "instructions": "Send the subscription amount to this MoMo number, then submit your payment screenshot, transaction ID, and the phone number you paid from. An admin will review and approve it within 24 hours."
  }'
)
on conflict (key) do update set value = excluded.value;
