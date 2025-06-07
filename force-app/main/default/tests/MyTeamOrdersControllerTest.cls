@isTest
private class MyTeamOrdersControllerTest {

    @isTest
    static void test_getTeamOrders_and_totalOrderSum_with_TestDataFactory() {
        // ────────────────────────────────────────────────────
        // 1) Création de l’utilisateur de test AVEC rôle
        // ────────────────────────────────────────────────────
        User testUser = TestDataFactory.createTestUser('utest', true);
        System.assertNotEquals(
            null,
            testUser.UserRoleId,
            'Le UserRole doit être renseigné par createTestUser'
        );

        // Définir les variables pour accueillir les données
        List<Account>     accounts;
        List<Product2>    products;
        List<PricebookEntry> pbes;
        List<Order>       orders;
        List<OrderItem>   items;

        // ────────────────────────────────────────────────────
        // 2) Dans le contexte de testUser : création des données
        // ────────────────────────────────────────────────────
        System.runAs(testUser) {
            // a) Accounts et produits
            accounts = TestDataFactory.createAccounts(1, 'CompteTest', 0);
            products = TestDataFactory.createProducts(1, 'Clothes');
            pbes     = TestDataFactory.createPricebookEntries(products, 150);

            // b) Création des Orders en DRAFT (statut obligatoire pour l'insert)
            orders   = TestDataFactory.createOrders(accounts, 3, 'Draft');

            // c) Création des OrderItem (pour le calcul de TotalAmount)
            items    = TestDataFactory.createOrderItems(orders, pbes, 1, 2);

            // d) Passage des commandes en ACTIVATED
            for (Order o : orders) {
                o.Status = 'Activated';
            }
            update orders;
        }

        // ────────────────────────────────────────────────────
        // 3) Exécution du contrôleur et assertions
        // ────────────────────────────────────────────────────
        Test.startTest();
        System.runAs(testUser) {
            MyTeamOrdersController ctrl = new MyTeamOrdersController();
            List<Order> teamOrders    = ctrl.teamOrders;
            Decimal     totalOrderSum = ctrl.totalOrderSum;

            // a) On doit récupérer exactement 3 commandes
            System.assertEquals(
                3,
                teamOrders.size(),
                'Le nombre de commandes retournées doit être 3'
            );

            // b) Calcul du total attendu à partir des OrderItem
            Decimal expectedSum = 0;
            for (OrderItem oi : [
                SELECT Quantity, UnitPrice
                FROM OrderItem
                WHERE OrderId IN :teamOrders
            ]) {
                expectedSum += oi.Quantity * oi.UnitPrice;
            }
            System.assertEquals(
                expectedSum,
                totalOrderSum,
                'Le total agrégé doit être la somme des OrderItem'
            );
        }
        Test.stopTest();
    }

    @isTest
    static void test_userSansRole_et_refresh() {
        // ────────────
        // 1) Création d’un user SANS rôle
        // ────────────
        User userNoRole = TestDataFactory.createTestUser('norole', false);
        // Forcer null dans la base pour simuler "sans rôle"
        userNoRole.UserRoleId = null;
        update userNoRole;

        // ────────────
        // 2) Création d’une commande pour ce user
        // ────────────
        System.runAs(userNoRole) {
            Account acc   = TestDataFactory.createAccounts(1, 'A', 0)[0];
            // On récupère la liste entière, pas de slice
            List<Product2> prods = TestDataFactory.createProducts(1, 'Fam');
            List<PricebookEntry> pbes = TestDataFactory.createPricebookEntries(prods, 100);
            // Création en Draft
            Order ord = TestDataFactory.createOrders(
                new List<Account>{ acc }, 1, 'Draft'
            )[0];
            // OrderItem pour TotalAmount
            TestDataFactory.createOrderItems(
                new List<Order>{ ord }, pbes, 1, 1
            );
            // Passage en Activated
            ord.Status = 'Activated';
            update ord;
        }

        // ────────────
        // 3) Exécution du contrôleur
        // ────────────
        Test.startTest();
        System.runAs(userNoRole) {
            MyTeamOrdersController ctrl = new MyTeamOrdersController();
            // Avec teamUserIds vide, on attend 0 commandes
            System.assertEquals(
                0,
                ctrl.teamOrders.size(),
                'Avec un user sans rôle, pas de commandes retournées'
            );
            // Couvre la méthode refresh()
            PageReference pr = ctrl.refresh();
            System.assertEquals(
                null,
                pr,
                'refresh() doit retourner null'
            );
        }
        Test.stopTest();
    }
}