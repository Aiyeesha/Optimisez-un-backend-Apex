@isTest
private class AccountServiceTest {

    @testSetup
    static void setupData() {
        // Création d’un compte
        List<Account> accounts = TestDataFactory.createAccounts(1, 'ClientTest', 0);
        Account acc = accounts[0];

        // Création des produits et entrées de prix
        List<Product2> products = TestDataFactory.createProducts(1, 'Shirts');
        List<PricebookEntry> entries = TestDataFactory.createPricebookEntries(products, 100);

        // Création d’une commande en draft
        List<Order> orders = TestDataFactory.createOrders(accounts, 1, 'Draft');

        // Ajout des lignes
        List<OrderItem> items = TestDataFactory.createOrderItems(orders, entries, 2, 2);

        // ✅ Activation après insertion
        for (Order o : orders) {
            o.Status = 'Activated';
        }
        update orders;
    }

    @isTest
    static void test_revenueCalculation_basic() {
        Account acc = [SELECT Id FROM Account WHERE Name LIKE 'ClientTest%' LIMIT 1];

        Set<Id> accountIds = new Set<Id>{acc.Id};
        Map<Id, Decimal> revenue = AccountService.calculateRevenueByAccount(accountIds);

        System.assertEquals(1, revenue.size(), '💥 Une seule entrée attendue');
        System.assertEquals(200, revenue.get(acc.Id), '💥 Le CA doit être de 100*2 = 200');
    }

    @isTest
    static void test_revenueCalculation_emptyAccountSet() {
        Map<Id, Decimal> revenue = AccountService.calculateRevenueByAccount(new Set<Id>());

        System.assertEquals(0, revenue.size(), '💥 Résultat vide attendu si aucun compte fourni');
    }

    @isTest
static void test_revenueCalculation_nullValues() {
    Account acc = TestDataFactory.createAccounts(1, 'ClientNull', 0)[0];
    Product2 p = TestDataFactory.createProducts(1, 'Misc')[0];
    PricebookEntry pbe = TestDataFactory.createPricebookEntries(new List<Product2>{p}, 100)[0];

    Order o = new Order(
        AccountId = acc.Id,
        Pricebook2Id = pbe.Pricebook2Id,
        EffectiveDate = Date.today(),
        Status = 'Draft'
    );
    insert o;

    // Prix à 0 : Salesforce refuse une ligne de commande avec une quantité de 0
    OrderItem oi = new OrderItem(
        OrderId = o.Id,
        PricebookEntryId = pbe.Id,
        Quantity = 1,
        UnitPrice = 0
    );
    insert oi;

    o.Status = 'Activated';
    update o;

    Map<Id, Decimal> revenue = AccountService.calculateRevenueByAccount(new Set<Id>{acc.Id});

    System.assertEquals(1, revenue.size(), '💥 Le compte doit être présent même si le CA est nul');
    System.assertEquals(0, revenue.get(acc.Id), '💥 CA nul attendu avec un prix unitaire à 0');
}

}