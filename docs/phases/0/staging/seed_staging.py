"""Staging only: test logins for the E2E and browser checks. Run with `manage.py shell < seed_staging.py` inside the STAGING web container.
Passwords come from the environment (E2E_*_PASSWORD); nothing is printed except the emails. Refuses to run outside the staging database."""
import os

from django.conf import settings
from django.db import connection

assert connection.settings_dict["NAME"] == "qbox_staging", "refusing: not the staging database"

from accounts.models import CustomUser
from platform_core.models import PlatformRole, PlatformRoleGrant
from platform_core.settings_registry import set_setting
from staff.models import CustomStaff

MERCHANT_EMAIL = "e2e-merchant@example.test"
merchant = CustomUser.objects.get(pk="fe4ae4e0-67fb-4966-bb09-93bb753effbc")  # the pilot merchant of the production copy (all its data is masked)
merchant.email = MERCHANT_EMAIL
merchant.email_verified = True
merchant.set_password(os.environ["E2E_MERCHANT_PASSWORD"])
merchant.save()
set_setting("shipping.pilot_accounts", MERCHANT_EMAIL, reason="staging test merchant")

root = CustomUser.objects.filter(role="super_admin").order_by("date_joined").first()
root.email = "e2e-super@example.test"
root.email_verified = True
root.set_password(os.environ["E2E_SUPER_PASSWORD"])
root.save()

for email, role_key, env in (("e2e-finance@example.test", PlatformRole.FINANCE, "E2E_FINANCE_PASSWORD"), ("e2e-readonly@example.test", PlatformRole.READ_ONLY, "E2E_READONLY_PASSWORD")):
    staff, _ = CustomStaff.objects.get_or_create(email=email, defaults={"name": email.split("@")[0], "phone_number": "0500000000", "role": "agent", "admin": root, "username": email})
    staff.set_password(os.environ[env])
    staff.is_active = True
    staff.admin = root
    staff.save()
    PlatformRoleGrant.objects.get_or_create(staff=staff, role=role_key, revoked_at__isnull=True, defaults={"reason": "staging test login"})
print("seeded:", MERCHANT_EMAIL, root.email, "e2e-finance@example.test", "e2e-readonly@example.test")
