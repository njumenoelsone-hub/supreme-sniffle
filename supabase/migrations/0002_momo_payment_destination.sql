-- =====================================================================
-- Adds the Mobile Money payment destination shown to students on the
-- "Upgrade to Premium" / manual payment screen (Module 9).
-- Kept in app_settings (not hardcoded in the app) so it can be updated
-- from the Admin Panel > Settings screen without a new app release.
-- =====================================================================

insert into public.app_settings (key, value) values
  (
    'momo_payment_destination',
    '{
      "provider": "MTN Mobile Money",
      "phone_number": "671509146",
      "account_name": "Marie France Tatiana Nyangono",
      "instructions": "Send the exact plan amount to this MTN MoMo number, then submit your Transaction ID and a screenshot of the confirmation for approval."
    }'
  )
on conflict (key) do update set value = excluded.value;
