/**
 * Unit tests for snapshot creation and storage boundaries.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
@IsTest
private class MDiffSnapshotServiceTest {

    private class StubScanner implements MDiffScanner {
        public List<MDiffModel.Component> scan(MDiffConfig cfg) {
            List<MDiffModel.Component> out = new List<MDiffModel.Component>();

            MDiffModel.Component c1 = new MDiffModel.Component();
            c1.type = MDiffConstants.TYPE_SCHEMA_OBJECT;
            c1.name = 'TestObj__c';
            c1.key = c1.type + '::' + c1.name;
            c1.displayPath = 'schema/objects/TestObj__c';
            c1.contentType = MDiffConstants.CONTENT_TEXT;
            c1.payload = 'apiName=TestObj__c\nlabel=TestObj\n';
            c1.hash = MDiffCrypto.sha256Hex(c1.payload);
            c1.risk = 'MEDIUM';
            out.add(c1);

            MDiffModel.Component c2 = new MDiffModel.Component();
            c2.type = MDiffConstants.TYPE_APEX_CLASS;
            c2.name = 'TestClass';
            c2.key = c2.type + '::' + c2.name;
            c2.displayPath = 'apex/classes/TestClass.cls';
            c2.contentType = MDiffConstants.CONTENT_TEXT;
            c2.payload = 'public class TestClass { public void x(){} }';
            c2.hash = MDiffCrypto.sha256Hex(c2.payload);
            c2.risk = 'MEDIUM';
            out.add(c2);

            return out;
        }
    }

    @IsTest
    static void createsSnapshotAndItems() {
        MDiffSnapshotService.setScannerForTest(new StubScanner());

        MDiffConfig cfg = new MDiffConfig();
        cfg.retentionDays = 30;
        cfg.storeLargePayloadsAsFiles = false;
        cfg.maxPerFamily = 100;

        Test.startTest();
        Id snapId = MDiffSnapshotService.takeSnapshot('Unit test', 'MANUAL', cfg);
        Test.stopTest();

        System.assertNotEquals(null, snapId, 'Snapshot should be created');

        MDiffSnapshot__c s = [SELECT Status__c, ItemCount__c FROM MDiffSnapshot__c WHERE Id = :snapId LIMIT 1];
        System.assertEquals('SUCCESS', s.Status__c);
        System.assertEquals(2, Integer.valueOf(s.ItemCount__c));

        List<MDiffSnapshotItem__c> items = [
            SELECT ComponentType__c, ComponentName__c, Hash__c, PayloadTruncated__c
            FROM MDiffSnapshotItem__c
            WHERE Snapshot__c = :snapId
        ];
        System.assertEquals(2, items.size());
    }

    @IsTest
    static void storesLargePayloadAsFileWhenEnabled() {
        MDiffSnapshotService.setScannerForTest(new MDiffScanner() {
            public List<MDiffModel.Component> scan(MDiffConfig cfg) {
                MDiffModel.Component c = new MDiffModel.Component();
                c.type = MDiffConstants.TYPE_APEX_CLASS;
                c.name = 'BigClass';
                c.key = c.type + '::' + c.name;
                c.displayPath = 'apex/classes/BigClass.cls';
                c.contentType = MDiffConstants.CONTENT_TEXT;

                String big = '';
                for (Integer i = 0; i < 200000; i++) big += 'a';
                c.payload = big;
                c.hash = MDiffCrypto.sha256Hex(big);
                c.risk = 'MEDIUM';
                return new List<MDiffModel.Component>{ c };
            }
        });

        MDiffConfig cfg = new MDiffConfig();
        cfg.retentionDays = 30;
        cfg.storeLargePayloadsAsFiles = true;
        cfg.maxPerFamily = 10;

        Test.startTest();
        Id snapId = MDiffSnapshotService.takeSnapshot('Big payload', 'MANUAL', cfg);
        Test.stopTest();

        MDiffSnapshotItem__c it = [
            SELECT PayloadTruncated__c, ContentDocumentId__c
            FROM MDiffSnapshotItem__c
            WHERE Snapshot__c = :snapId
            LIMIT 1
        ];
        System.assertEquals(true, it.PayloadTruncated__c, 'Large payload should be truncated inline');
        System.assertNotEquals(null, it.ContentDocumentId__c, 'Large payload should be stored as a File');
    }
}
