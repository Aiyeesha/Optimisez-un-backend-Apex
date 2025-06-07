@isTest
private class UpdateAllAccountsSchedulerTest {

    /**
     * ✅ Vérifie que le scheduler planifie bien le batch avec cron.
     */
    @isTest
    static void test_scheduleWeeklyBatch_createsJob() {
        Test.startTest();
        UpdateAllAccountsScheduler.scheduleWeeklyBatch();
        Test.stopTest();

        List<CronTrigger> jobs = [
            SELECT Id, CronJobDetail.Name, State
            FROM CronTrigger
            WHERE CronJobDetail.Name = 'Weekly_UpdateAllAccountsBatch'
        ];

        System.assertEquals(1, jobs.size(),
            '💥 Un seul job hebdomadaire doit être programmé.');
        System.assertEquals('WAITING', jobs[0].State,
            '💥 Le job doit être en attente (WAITING).');
    }

    /**
     * ✅ Vérifie qu’un job peut être programmé manuellement.
     */
    @isTest
    static void test_manual_schedule_executesSchedulerLogic() {
        UpdateAllAccountsScheduler scheduler = new UpdateAllAccountsScheduler();
        String cronExpr = '0 0 1 * * ?'; // chaque jour à 01h

        Test.startTest();
        String jobId = System.schedule('TestSchedulerJob', cronExpr, scheduler);
        Test.stopTest();

        CronTrigger job = [
            SELECT Id, CronJobDetail.Name, State
            FROM CronTrigger
            WHERE CronJobDetail.Name = 'TestSchedulerJob'
            LIMIT 1
        ];

        System.assertEquals('WAITING', job.State,
            '💥 Le job doit être en état WAITING');
    }
}