from django.contrib.auth.hashers import make_password
from verification.models import VerificationChallenge

c = VerificationChallenge.objects.filter(status__in=["pending", "sent"]).order_by("-created_at").first()  # the challenge the login just opened
c.code_hash = make_password("000000")
c.save(update_fields=["code_hash"])
print("otp-set")
