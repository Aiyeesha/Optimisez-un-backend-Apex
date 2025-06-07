global class UpdateAllAccountsScheduler implements Schedulable {

    /**
     * Méthode appelée automatiquement par Salesforce selon le cron.
     */
    global void execute(SchedulableContext sc) {
        System.debug('⏰ Lancement du batch via scheduler...');
        Database.executeBatch(new UpdateAllAccountsBatch(), 200);
    }

    /**
     * Méthode utilitaire pour planifier le job chaque dimanche à 22h.
     */
    public static void scheduleWeeklyBatch() {
        String jobName = 'Weekly_UpdateAllAccountsBatch';
        String cronExpr = '0 0 22 ? * 1'; // Dimanche à 22h (heure org)

        // 🔄 Supprimer un éventuel job existant avec le même nom
        for (CronTrigger job : [
            SELECT Id, CronJobDetail.Name
            FROM CronTrigger
            WHERE CronJobDetail.Name = :jobName
        ]) {
            System.abortJob(job.Id);
            System.debug('🧹 Job existant annulé : ' + jobName);
        }

        // ✅ Planification du job
        System.schedule(jobName, cronExpr, new UpdateAllAccountsScheduler());
        System.debug('📆 Job planifié : ' + jobName + ' à ' + cronExpr);
    }
}
