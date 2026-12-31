/**
 * Service métier pour le chiffre d'affaires (CA) des comptes.
 *
 * Règle unique, partagée par le trigger et par le batch :
 * CA = somme des NetAmount__c (frais de livraison déduits) des commandes activées.
 *
 * `without sharing` : le CA est un total système. Avec `with sharing`, un
 * utilisateur qui ne voit qu'une partie des commandes d'un compte écrirait
 * un total partiel.
 */
public without sharing class AccountService {

    /**
     * Calcule le CA de chaque compte à partir de toutes ses commandes activées.
     *
     * @param accountIds Ids des comptes à traiter
     * @return CA par compte ; un compte sans commande activée est absent de la Map
     */
    public static Map<Id, Decimal> calculateRevenueByAccount(Set<Id> accountIds) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();

        if (accountIds == null || accountIds.isEmpty()) {
            return result;
        }

        for (AggregateResult row : [
            SELECT AccountId accId, SUM(NetAmount__c) total
            FROM Order
            WHERE Status = 'Activated'
              AND AccountId IN :accountIds
            GROUP BY AccountId
        ]) {
            Decimal total = (Decimal) row.get('total');
            result.put((Id) row.get('accId'), total != null ? total : 0);
        }

        return result;
    }

    /**
     * Remplace le CA des comptes par le total recalculé.
     * Relancer la méthode donne toujours le même résultat : rien n'est ajouté
     * à la valeur existante.
     */
    public static void recalculateRevenue(Set<Id> accountIds) {
        Map<Id, Decimal> revenueByAccount = calculateRevenueByAccount(accountIds);

        List<Account> accountsToUpdate = new List<Account>();
        for (Id accId : revenueByAccount.keySet()) {
            accountsToUpdate.add(new Account(
                Id = accId,
                Chiffre_d_affaire__c = revenueByAccount.get(accId)
            ));
        }

        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }
}
