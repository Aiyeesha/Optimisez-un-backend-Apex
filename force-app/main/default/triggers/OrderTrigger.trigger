trigger OrderTrigger on Order (before insert, before update, after update) {

    if (Trigger.isBefore && Trigger.isInsert && TriggerHelper.isFirstRun('Order_beforeInsert')) {
        OrderTriggerHandler.beforeInsert(Trigger.new);
    }

    if (Trigger.isBefore && Trigger.isUpdate && TriggerHelper.isFirstRun('Order_beforeUpdate')) {
        OrderTriggerHandler.beforeUpdate(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isAfter && Trigger.isUpdate && TriggerHelper.isFirstRun('Order_afterUpdate')) {
        OrderTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
    }
}
