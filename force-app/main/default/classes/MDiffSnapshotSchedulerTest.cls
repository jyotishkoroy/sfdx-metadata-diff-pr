/**
 * Unit tests for scheduler rescheduling.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
@IsTest
private class MDiffSnapshotSchedulerTest {

    @IsTest
    static void reschedulesWhenEnabled() {
        insert new MDiffSettings__c(
            Name = 'Default',
            EnableScheduled__c = true,
            CronExpression__c = '0 0 3 * * ?',
            RetentionDays__c = 5,
            TrackSchema__c = true,
            TrackApex__c = true,
            TrackFlows__c = true,
            TrackVisualforce__c = false,
            MaxPerFamily__c = 100,
            StoreLargePayloadsAsFiles__c = false,
            IncludeManagedPackages__c = false,
            ApiVersion__c = '60.0'
        );

        Test.startTest();
        MDiffSnapshotScheduler.rescheduleIfNeeded();
        Test.stopTest();

        Integer jobs = [SELECT COUNT() FROM CronTrigger WHERE CronJobDetail.Name = :MDiffConstants.JOB_NAME];
        System.assert(jobs >= 1, 'A scheduled job should be created');
    }
}
