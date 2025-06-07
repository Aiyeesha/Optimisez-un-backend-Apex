@isTest
public class TestDataFactory {

    // =============================
    // 🔧 1. MÉTHODES "GENERATE" (Sans DML)
    // =============================

    public static List<Account> generateAccounts(Integer count, String prefix, Decimal caInitial) {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < count; i++) {
            accounts.add(new Account(
                Name = prefix + ' ' + i,
                Chiffre_d_affaire__c = caInitial
            ));
        }
        return accounts;
    }

    public static List<Product2> generateProducts(Integer count, String family) {
        List<Product2> products = new List<Product2>();
        for (Integer i = 0; i < count; i++) {
            products.add(new Product2(
                Name = 'Produit ' + i,
                ProductCode = 'CODE' + i,
                Family = family,
                IsActive = true
            ));
        }
        return products;
    }

    public static List<PricebookEntry> generatePricebookEntries(List<Product2> products, Decimal unitPrice) {
        Id standardPB = Test.getStandardPricebookId();
        List<PricebookEntry> entries = new List<PricebookEntry>();
        for (Product2 p : products) {
            entries.add(new PricebookEntry(
                Product2Id = p.Id,
                Pricebook2Id = standardPB,
                UnitPrice = unitPrice,
                IsActive = true
            ));
        }
        return entries;
    }

    public static List<Order> generateOrders(List<Account> accounts, Integer ordersPerAccount, String status) {
        Id pricebookId = Test.getStandardPricebookId();
        List<Order> orders = new List<Order>();
        for (Account acc : accounts) {
            for (Integer i = 0; i < ordersPerAccount; i++) {
                orders.add(new Order(
                    AccountId = acc.Id,
                    Pricebook2Id = pricebookId,
                    EffectiveDate = Date.today(),
                    Status = status
                ));
            }
        }
        return orders;
    }

    public static List<OrderItem> generateOrderItems(List<Order> orders, List<PricebookEntry> entries, Integer minQty, Integer maxQty) {
        List<OrderItem> items = new List<OrderItem>();
        Integer entryCount = entries.size();
        for (Order o : orders) {
            Integer randomIndex = Math.mod(Math.abs(Crypto.getRandomInteger()), entryCount);
            PricebookEntry pbe = entries[randomIndex];
            Integer qty = Math.max(minQty, Math.mod(Crypto.getRandomInteger(), maxQty + 1));
            items.add(new OrderItem(
                OrderId = o.Id,
                PricebookEntryId = pbe.Id,
                Quantity = qty,
                UnitPrice = pbe.UnitPrice // ✅ corrigé — grâce à récupération post-insert
            ));
        }
        return items;
    }

    // =============================
    // 🧱 2. MÉTHODES "CREATE" (Avec DML)
    // =============================

    public static List<Account> createAccounts(Integer count, String prefix, Decimal caInitial) {
        List<Account> accs = generateAccounts(count, prefix, caInitial);
        insert accs;
        return accs;
    }

    public static List<Product2> createProducts(Integer count, String family) {
        List<Product2> products = generateProducts(count, family);
        insert products;
        return products;
    }

    public static List<PricebookEntry> createPricebookEntries(List<Product2> products, Decimal unitPrice) {
        List<PricebookEntry> entries = generatePricebookEntries(products, unitPrice);
        insert entries;

        // ✅ Requête post-insertion pour récupérer les UnitPrice valides
        Set<Id> ids = new Set<Id>();
        for (PricebookEntry pbe : entries) {
            ids.add(pbe.Id);
        }

        return [SELECT Id, Product2Id, UnitPrice, Pricebook2Id FROM PricebookEntry WHERE Id IN :ids];
    }

    public static List<Order> createOrders(List<Account> accounts, Integer ordersPerAccount, String status) {
        List<Order> orders = generateOrders(accounts, ordersPerAccount, status);
        insert orders;
        return orders;
    }

    public static List<OrderItem> createOrderItems(List<Order> orders, List<PricebookEntry> entries, Integer minQty, Integer maxQty) {
        List<OrderItem> items = generateOrderItems(orders, entries, minQty, maxQty);
        insert items;
        return items;
    }

    // =============================
    // 👤 UTILISATEUR
    // =============================

    public static User createTestUser(String aliasPrefix, Boolean withRole) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            Username = aliasPrefix + DateTime.now().getTime() + '@test.com',
            Alias = aliasPrefix.substring(0, Math.min(8, aliasPrefix.length())),
            LastName = aliasPrefix + '_Test',
            Email = aliasPrefix + '@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Europe/Paris',
            ProfileId = p.Id
        );

        if (withRole) {
            List<UserRole> roles = [SELECT Id FROM UserRole LIMIT 1];
            if (!roles.isEmpty()) {
                u.UserRoleId = roles[0].Id;
            }
        }

        insert u;
        return u;
    }
}
