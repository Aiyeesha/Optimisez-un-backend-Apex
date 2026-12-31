trigger OrderTrigger on Order (before insert, before update, after update) {

    if (Trigger.isBefore && Trigger.isInsert) {
        OrderTriggerHandler.beforeInsert(Trigger.new);
    }

    if (Trigger.isBefore && Trigger.isUpdate) {
        OrderTriggerHandler.beforeUpdate(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isAfter && Trigger.isUpdate) {
        OrderTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
    }
}
