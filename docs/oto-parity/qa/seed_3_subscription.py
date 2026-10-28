# Part 3 (qbox_e2e_f only): an active subscription, so the panel's premium gate is open.
import os
from datetime import timedelta
from decimal import Decimal

from django.db import connection
from django.utils import timezone

assert os.environ.get("QBOX_LOCAL_DEMO") == "1" and connection.settings_dict["NAME"] == "qbox_e2e_f"
from accounts.models import CustomUser
from subscription.models import Plan, Subscription

user = CustomUser.objects.get(email="demo.merchant@qbox.local")
Subscription.objects.filter(user=user).exclude(status="active").delete()
if not Subscription.objects.filter(user=user, status="active").exists():
    plan, _ = Plan.objects.get_or_create(name="Merchant Annual", account_type="MERCHANT", defaults={"price": Decimal("0.00")})
    Subscription.objects.create(user=user, plan=plan, status="active", starts_at=timezone.now() - timedelta(days=1), ends_at=timezone.now() + timedelta(days=300))
print("subs", list(Subscription.objects.filter(user=user).values_list("status", flat=True)))
