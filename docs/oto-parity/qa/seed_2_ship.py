# Part 2 of the local e2e seed (qbox_e2e_f only): ship two drafts with the FAKE carrier, move one in transit and one to delivered + a return.
import os

from django.conf import settings
from django.db import connection

assert os.environ.get("QBOX_LOCAL_DEMO") == "1" and connection.settings_dict["NAME"] == "qbox_e2e_f"
from accounts.models import Account, CustomUser  # noqa: E402
from shipments.models import Shipment  # noqa: E402
from shipments.services import state_machine as sm  # noqa: E402
from shipping.outbox import run_pending_now  # noqa: E402
from shipping.services import merchant_returns  # noqa: E402
from shipping.testing import client_for  # noqa: E402

settings.ALLOWED_HOSTS = [*settings.ALLOWED_HOSTS, "testserver"]
user = CustomUser.objects.get(email="demo.merchant@qbox.local")
account = Account.objects.get(user=user)
client = client_for(user)
drafts = [s for s in Shipment.objects.filter(owner_account=account, status="DRAFT").order_by("created_at") if not (s.metadata or {}).get("f_seed")]
if not Shipment.objects.filter(owner_account=account, metadata__has_key="f_seed_shipped").exists():
    for shipment, path in ((drafts[-2], ("PICKED_UP", "IN_TRANSIT")), (drafts[-1], ("PICKED_UP", "IN_TRANSIT", "OUT_FOR_DELIVERY", "DELIVERED"))):
        r = client.post(f"/api/v1/merchant-shipping/shipments/{shipment.public_id}/ship/", {"service_code": "standard"}, format="json", HTTP_IDEMPOTENCY_KEY=f"f-seed-{shipment.pk}")
        print("ship", r.status_code)
        run_pending_now()
        for status in path:
            current = Shipment.objects.get(pk=shipment.pk)
            print(current.status, "->", status, sm.can_transition(current.status, status))
            if sm.can_transition(current.status, status):
                sm.transition(current, status, reason="local e2e seed")
        Shipment.objects.filter(pk=shipment.pk).update(metadata={**Shipment.objects.get(pk=shipment.pk).metadata, "f_seed_shipped": True})
    delivered = Shipment.objects.get(pk=drafts[-1].pk)
    if delivered.status == "DELIVERED":
        merchant_returns.create_from_panel(user=user, account=account, shipment=delivered, reason_code="DAMAGED", reason_text="Box was crushed", idempotency_key="f-e2e-return")
print("statuses", list(Shipment.objects.filter(owner_account=account).values_list("kind", "status")))
