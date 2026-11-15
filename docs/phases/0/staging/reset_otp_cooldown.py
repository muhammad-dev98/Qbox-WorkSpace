from datetime import timedelta

from django.core.cache import cache
from django.db.models import F

from verification.models import VerificationChallenge

VerificationChallenge.objects.update(created_at=F("created_at") - timedelta(hours=2))  # staging only: ages the one-code-a-minute cooldown, keeps the order, deletes nothing
cache.clear()
print("cooldown-reset")
