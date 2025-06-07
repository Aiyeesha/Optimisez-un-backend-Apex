@isTest
private class OrderTriggerHandlerTest {

    @isTest
    static void test_updateAccountRevenue_withoutPrecalculatedNetAmount() {
        User commercial = TestDataFactory.createTestUser('comResilient', true);

        System.runAs(commercial) {
            // 1. Créer un compte
            Account acc = TestDataFactory.createAccounts(1, 'ResilientClient', 0)[0];

            // 2. Créer produit + PBE
            Product2 prod = TestDataFactory.createProducts(1, 'Shoes')[0];
            PricebookEntry pbe = TestDataFactory.createPricebookEntries(new List<Product2>{prod}, 40)[0];

            // 3. Créer la commande (en Draft obligatoirement)
            Order o = new Order(
                AccountId = acc.Id,
                Pricebook2Id = pbe.Pricebook2Id,
                EffectiveDate = Date.today(),
                Status = 'Draft',
                ShipmentCost__c = 10
            );
            insert o;

            // 4. Ajouter un OrderItem
            OrderItem oi = new OrderItem(
                OrderId = o.Id,
                PricebookEntryId = pbe.Id,
                Quantity = 2,
                UnitPrice = 40
            );
            insert oi;

            // 5. Activer la commande (⚠️ via UPDATE obligatoire)
            o.Status = 'Activated';
            update o;

            // 6. Appel du calcul résilient (indépendant de NetAmount__c)
            Test.startTest();
            OrderTriggerHandler.updateAccountRevenue(new List<Order>{o});
            Test.stopTest();

            // 7. Vérification du CA
            Account updated = [SELECT Chiffre_d_affaire__c FROM Account WHERE Id = :acc.Id];
            Decimal expected = (40 * 2) - 10; // 80 - 10 = 70

            System.assertEquals(expected, updated.Chiffre_d_affaire__c,
                '💥 Le CA doit être correctement recalculé même sans NetAmount__c pré-rempli.');
        }
    }
}