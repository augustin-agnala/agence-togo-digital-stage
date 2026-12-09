"""EXEMPLE RECONSTRUIT : scénario Locust générique de montée en charge.

Plateforme et routes fictives. Lancement sans interface, montée progressive :

    locust -f locustfile.py --host https://portail.example \
           --headless -u 500 -r 10 -t 15m --csv resultats/portail

Le seuil retenu pendant le stage était un temps de réponse sous 500 ms
à la charge visée ; la vérification en fin de test reprend ce critère.
"""

import os
import random

from locust import HttpUser, between, events, task

SEUIL_P95_MS = int(os.environ.get("SEUIL_P95_MS", "500"))
TAUX_ERREUR_MAX = float(os.environ.get("TAUX_ERREUR_MAX", "0.01"))


class Citoyen(HttpUser):
    """Un visiteur qui consulte le portail, cherche une démarche et se connecte."""

    wait_time = between(1, 5)

    def on_start(self):
        identifiant = f"test{random.randint(1, 200):03d}"
        self.client.post(
            "/api/auth/login",
            json={"login": identifiant, "password": os.environ.get("MOT_DE_PASSE_TEST", "changeme")},
            name="/api/auth/login",
        )

    @task(5)
    def accueil(self):
        self.client.get("/", name="/")

    @task(3)
    def recherche(self):
        terme = random.choice(["acte", "certificat", "permis", "impots"])
        self.client.get(f"/api/demarches?q={terme}", name="/api/demarches?q=[terme]")

    @task(2)
    def detail(self):
        self.client.get(f"/api/demarches/{random.randint(1, 50)}", name="/api/demarches/[id]")

    @task(1)
    def depot(self):
        with self.client.post(
            "/api/demandes",
            json={"demarche": random.randint(1, 50), "commentaire": "test de charge"},
            name="/api/demandes",
            catch_response=True,
        ) as reponse:
            if reponse.status_code not in (200, 201):
                reponse.failure(f"code {reponse.status_code}")


@events.quitting.add_listener
def verdict(environment, **_kwargs):
    """Fait échouer le test (code de sortie 1) si les seuils ne sont pas tenus."""
    total = environment.stats.total
    p95 = total.get_response_time_percentile(0.95) or 0
    if total.fail_ratio > TAUX_ERREUR_MAX:
        print(f"ÉCHEC : taux d'erreur {total.fail_ratio:.2%} > {TAUX_ERREUR_MAX:.0%}")
        environment.process_exit_code = 1
    elif p95 > SEUIL_P95_MS:
        print(f"ÉCHEC : p95 {p95:.0f} ms > {SEUIL_P95_MS} ms")
        environment.process_exit_code = 1
    else:
        print(f"OK : p95 {p95:.0f} ms, erreurs {total.fail_ratio:.2%}")
