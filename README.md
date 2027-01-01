# Optimisez-un-backend-Apex

> **Projet de formation** OpenClassrooms (titre RNCP niveau 6), réalisé sur un scénario d'entreprise fictif. Ce n'est pas une mission client.

## Contexte  
Ce projet regroupe les développements Apex réalisés pour FASHA, multinationale de distribution de vêtements dans le scénario de la formation.  
Il vise à :
- Calculer et mettre à jour le chiffre d’affaires des comptes (`Chiffre_d_affaire__c`) de manière bulkifiée et asynchrone.
- Calculer et maintenir le `NetAmount__c` des commandes (`Order`) avant insertion et mise à jour.
- Proposer un contrôleur Lightning / Visualforce pour l’affichage des commandes de l’équipe.
- Mettre en place un Batch Apex planifié hebdomadairement pour recalculer globalement le CA des comptes.
- Respecter les bonnes pratiques Salesforce (bulkification, handler pattern, tests, FLS, partage…).

---

## Structure du dépôt (conforme SFDX)

```
force-app/main/default/
├── classes/                    # Classes Apex (logique métier, service, batch…)
│   ├── AccountService.cls
│   ├── MyTeamOrdersController.cls
│   ├── OrderTriggerHandler.cls
│   ├── UpdateAccountRevenueAsync.cls
│   ├── UpdateAllAccountsBatch.cls
│   ├── UpdateAllAccountsScheduler.cls
│   └── TestDataFactory.cls
│
├── triggers/                  # Triggers Apex
│   └── OrderTrigger.trigger
│
├── tests/                     # Classes de tests unitaires (bonne séparation)
│   ├── AccountServiceTest.cls
│   ├── MyTeamOrdersControllerTest.cls
│   ├── OrderTriggerHandlerTest.cls
│   ├── UpdateAllAccountsBatchTest.cls
│   └── UpdateAllAccountsSchedulerTest.cls
│
├── pages/                     # Pages Visualforce
│   └── MyTeamOrders.page
│
├── objects/                   # Custom Metadata, objets personnalisés ou configs XML (si besoin)
├── scripts/                   # Scripts de déploiement ou d’exécution manuelle (facultatif)
└── test-results/              # Résultats de tests (format .json/.txt généré automatiquement)
```

---

## Prérequis  

- **Salesforce CLI** v2.86.9  
- **VS Code** avec extensions Apex, Salesforce CLI, Prettier, ESLint  
- Accès à une **Dev Hub** pour créer des scratch orgs ou accès à une sandbox  

---

## Installation & Déploiement  

1. **Cloner le dépôt**  
   ```bash
   git clone https://github.com/Aiyeesha/Optimisez-un-backend-Apex.git
   cd Optimisez-un-backend-Apex
   ```
2. **Créer un scratch org** (ou authentifier une sandbox)  
   ```bash
   sf org create scratch --definition-file config/project-scratch-def.json --alias FASHA_Dev --set-default
   ```
3. **Déployer la source**  
   ```bash
   sf project deploy start --source-dir force-app
   ```
4. **Exécuter les tests**
   ```bash
   sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 10
   ```

---

## Fonctionnalités principales

### 🔢 Calcul `NetAmount__c`
- Via `OrderTriggerHandler.calculateNetAmount()`
- `(UnitPrice * Quantity)` de tous les OrderItem - `ShipmentCost__c` de la commande.

### 💰 Mise à jour du chiffre d’affaires `Chiffre_d_affaire__c`
- CA = somme des `NetAmount__c` (frais de livraison déduits) des commandes activées. Règle unique dans `AccountService`, utilisée par le trigger et par le batch
- Déclenchée automatiquement via trigger (`after update`) → `@future`
- Recalcul global via Batch Apex → planifié chaque semaine (dimanche à 22h). La valeur est remplacée, jamais cumulée : le batch peut être relancé sans risque

### 👥 Visualisation des commandes d’équipe
- `MyTeamOrdersController` permet d’afficher les commandes de tous les utilisateurs ayant le même `UserRoleId`.

---

## Bonnes pratiques appliquées

- **Trigger Framework** avec un seul trigger par objet.
- **Classes Handlers** dédiées à la logique métier.
- **Code 100 % bulkifié** (aucune requête ni DML en boucle).
- **Utilisation de collections (Set, Map)** pour optimiser le traitement.
- **Asynchrone** : `@future`, `Batchable`, `Schedulable`
- **Tests unitaires robustes**, avec `TestDataFactory`, `@testSetup`, 14 tests réussis au dernier contrôle (1er janvier 2027, simulation de déploiement dans une org Developer Edition), couverture de 96 %. Rapport : `test-results/test-result-2027-01-01.txt`. Les autres fichiers du dossier sont ceux du rapport d'origine (juin 2025, 8 tests).
- **Sécurité** : `with sharing` et contrôle FLS sur `MyTeamOrdersController`. `AccountService` est en `without sharing`, car le CA est un total système.
- **Lisibilité** : documentation et commentaires ApexDoc, conventions de nommage claires.

## Tests Apex sur GitHub

À chaque pull request qui change le code, le contrôle « Apex » lance les tests en simulation (`--dry-run`) dans une org Salesforce. Rien n'y est enregistré. Il a besoin du secret `SFDX_AUTH_URL` ; sans lui, il est ignoré.

Utiliser une org réservée aux tests : ce secret donne accès à toute l'org.

```powershell
(sf org auth show-sfdx-auth-url --target-org <alias> --json | ConvertFrom-Json).result.sfdxAuthUrl | gh secret set SFDX_AUTH_URL --repo Aiyeesha/Optimisez-un-backend-Apex
```

La valeur va directement dans GitHub, sans s'afficher.

---

## Lien livrable

➡️ **https://github.com/Aiyeesha/Optimisez-un-backend-Apex**

---

## Auteur

Projet réalisé par Aïcha Imène DAHOUMANE, dans le cadre du titre RNCP niveau 6 « Développeur Concepteur Logiciel » (OpenClassrooms, spécialisation Salesforce).
