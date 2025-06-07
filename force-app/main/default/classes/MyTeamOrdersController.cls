public with sharing class MyTeamOrdersController {
    // Propriétés exposées à la page VF
    public List<Order> teamOrders       { get; private set; }
    public Decimal       totalOrderSum  { get; private set; }
    
    // Stocke les Ids des utilisateurs du même rôle que le courant
    private Set<Id>      teamUserIds;
    
    // Constructeur : on initialise tout d’un coup
    public MyTeamOrdersController() {
        // 1. Récupérer le rôle de l’utilisateur courant
        Id userId = UserInfo.getUserId();
        User me = [
            SELECT UserRoleId
            FROM User
            WHERE Id = :userId
            LIMIT 1
        ];
        if (me.UserRoleId == null) {
            teamUserIds = new Set<Id>();
        } else {
            // 2. Construire la liste des collègues du même rôle
            teamUserIds = new Set<Id>();
            for (User u : [
                SELECT Id
                FROM User
                WHERE UserRoleId = :me.UserRoleId
            ]) {
                teamUserIds.add(u.Id);
            }
        }
        
        // 3. Charger commandes + calculer le total
        loadTeamOrders();
    }
    
    // Méthode privée pour charger la liste et sommer
    private void loadTeamOrders() {
        // Sécurité FLS en mode lecture
        // (stripInaccessible enlève les champs non accessibles)
        List<Order> raw = [
            SELECT Id, Name, TotalAmount, Status,
                   Account.Name
            FROM Order
            WHERE Status = 'Activated'
              AND OwnerId IN :teamUserIds
            ORDER BY EffectiveDate DESC
        ];
        // Appliquer le FLS
        teamOrders = (List<Order>) 
            Security.stripInaccessible(
              AccessType.READABLE, raw
            ).getRecords();
        
        // Calcul du total à partir de la liste filtrée
        Decimal sum = 0;
        for (Order o : teamOrders) {
            sum += (o.TotalAmount == null ? 0 : o.TotalAmount);
        }
        totalOrderSum = sum;
    }
    
    // Bouton “Rafraîchir” depuis VF
    public PageReference refresh() {
        loadTeamOrders();
        return null;
    }
}
