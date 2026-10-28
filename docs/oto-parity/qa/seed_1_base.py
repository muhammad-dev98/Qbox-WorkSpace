# LOCAL e2e DB only (qbox_e2e_f on 127.0.0.1): run after `seed_integrations_demo` with
#   QBOX_LOCAL_DEMO=1 DJANGO_ENV=test DJANGO_ENV_FILE=.../env.e2e-f venv/bin/python manage.py shell -c "exec(open('.../f_seed_fullstack.py').read())"
# Adds to the demo merchant: a FAKE carrier with rate cards, wallet credit, shipments in several tabs, a delivered one with a return,
# and one simulator locker with telemetry. Safe to run twice (skips when the marker shipment exists).
import os

from django.conf import settings
from django.db import connection

assert os.environ.get("QBOX_LOCAL_DEMO") == "1" and settings.DJANGO_ENV in ("local", "test"), "local demo database only"
assert connection.settings_dict["HOST"] in ("127.0.0.1", "localhost") and connection.settings_dict["NAME"] == "qbox_e2e_f", "the qbox_e2e_f database only"

from accounts.models import CustomUser  # noqa: E402
from cameras.models import Camera  # noqa: E402
from financial.services import grant_credit  # noqa: E402
from platform_core import settings_registry  # noqa: E402
from shipments.models import Shipment  # noqa: E402
from shipments.services import state_machine as sm  # noqa: E402
from shipments.services.device_simulator import DeviceSimulator  # noqa: E402
from shipping.services import merchant_returns  # noqa: E402
from shipping.testing import client_for, make_carrier_setup, make_qbox, make_warehouse  # noqa: E402

user = CustomUser.objects.get(email="demo.merchant@qbox.local")
account = user.account if hasattr(user, "account") else None
from accounts.models import Account  # noqa: E402

account = Account.objects.get(user=user)
settings_registry.set_setting("shipping.pilot_accounts", user.email, reason="local e2e seed")
if not Shipment.objects.filter(owner_account=account, metadata__f_seed=True).exists():
    from shipments.models import CarrierAccount

    if not CarrierAccount.objects.filter(code="smsa-main").exists():
        make_carrier_setup(config={"rates_api": False})
    settings.ALLOWED_HOSTS = [*settings.ALLOWED_HOSTS, "testserver"]  # the in-process API client of this script only
    grant_credit(account=account, amount_minor=500_000, reason="local e2e money", idempotency_key=f"f-e2e-seed-{account.pk}")
    warehouse = make_warehouse(user, city="Riyadh")
    client = client_for(user)
    recipient = {"name": "Ahmed Ali", "phone": "0551112233", "address": {"short_address": "JEDA4321", "city": "Jeddah", "district": "Al Rawdah"}}
    parcel = {"weight_grams": 1200, "length_mm": 300, "width_mm": 200, "height_mm": 100, "description": "Books"}
    made = []
    for n in range(6):
        response = client.post("/api/v1/merchant-shipping/shipments/", {"recipient": recipient, "parcel": parcel, "warehouse_id": str(warehouse.id)}, format="json")
        assert response.status_code == 201, response.content
        made.append(Shipment.objects.get(public_id=response.json()["data"]["id"]))
    Shipment.objects.filter(pk=made[0].pk).update(metadata={**made[0].metadata, "f_seed": True})
    for shipment, path in ((made[3], ("CANCELLED",)), (made[4], ("PICKED_UP", "IN_TRANSIT")), (made[5], ("PICKED_UP", "IN_TRANSIT", "OUT_FOR_DELIVERY", "DELIVERED"))):
        for status in path:
            current = Shipment.objects.get(pk=shipment.pk)
            if sm.can_transition(current.status, status):
                sm.transition(current, status, reason="local e2e seed")
    print("statuses", list(Shipment.objects.filter(owner_account=account).values_list("status", flat=True)))
    delivered = Shipment.objects.get(pk=made[5].pk)
    if delivered.status == "DELIVERED":
        merchant_returns.create_from_panel(user=user, account=account, shipment=delivered, reason_code="DAMAGED", reason_text="Box was crushed", idempotency_key="f-e2e-return")
    device = make_qbox(owner=user)
    type(device).objects.filter(pk=device.pk).update(name="Shop locker (simulator)")
    device.refresh_from_db()
    Camera.objects.get_or_create(device=device, camera_uid="cam_ext", defaults={"role": "EXTERNAL", "status": "ONLINE"})
    sim = DeviceSimulator(device).control_plane()
    sim.announce()
    for _ in range(3):
        sim.telemetry()
    print("device", device.device_uid)
print("seeded")
