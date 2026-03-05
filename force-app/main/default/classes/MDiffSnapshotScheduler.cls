/**
 * Scheduled entrypoint for periodic snapshots.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
global class MDiffSnapshotScheduler implements Schedulable {
    global void execute(SchedulableContext ctx) {
        // Scheduled Apex runs in system context.
        MDiffSnapshotService.takeSnapshot('Scheduled snapshot', 'SCHEDULED');
    }

    public static void rescheduleIfNeeded() {
        MDiffConfig cfg = MDiffConfig.load();
        String cron = (cfg != null && !String.isBlank(cfg.cronExpression)) ? cfg.cronExpression : MDiffConstants.DEFAULT_CRON;

        // Abort existing jobs with our name.
        for (CronTrigger ct : [
            SELECT Id, CronJobDetail.Name, State
            FROM CronTrigger
            WHERE CronJobDetail.Name = :MDiffConstants.JOB_NAME
        ]) {
            try { System.abortJob(ct.Id); } catch (Exception ignore) {}
        }

        if (cfg != null && cfg.enableScheduled == true) {
            System.schedule(MDiffConstants.JOB_NAME, cron, new MDiffSnapshotScheduler());
        }
    }
}
