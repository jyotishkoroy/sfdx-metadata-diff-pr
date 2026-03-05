/**
 * Unit tests for diff calculation and controller surfaces.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
@IsTest
private class MDiffUiControllerTest {

    private class StubScannerV1 implements MDiffScanner {
        public List<MDiffModel.Component> scan(MDiffConfig cfg) {
            MDiffModel.Component a = new MDiffModel.Component();
            a.type = MDiffConstants.TYPE_SCHEMA_FIELD;
            a.name = 'Obj__c.Field__c';
            a.key = a.type + '::' + a.name;
            a.displayPath = 'schema/fields/Obj__c.Field__c';
            a.payload = 'type=Text\nlength=10\n';
            a.hash = MDiffCrypto.sha256Hex(a.payload);
            a.risk = 'MEDIUM';

            MDiffModel.Component b = new MDiffModel.Component();
            b.type = MDiffConstants.TYPE_APEX_TRIGGER;
            b.name = 'Tg';
            b.key = b.type + '::' + b.name;
            b.displayPath = 'apex/triggers/Tg.trigger';
            b.payload = 'trigger Tg on Obj__c (before insert) { }';
            b.hash = MDiffCrypto.sha256Hex(b.payload);
            b.risk = 'HIGH';

            return new List<MDiffModel.Component>{ a, b };
        }
    }

    private class StubScannerV2 implements MDiffScanner {
        public List<MDiffModel.Component> scan(MDiffConfig cfg) {
            MDiffModel.Component a = new MDiffModel.Component();
            a.type = MDiffConstants.TYPE_SCHEMA_FIELD;
            a.name = 'Obj__c.Field__c';
            a.key = a.type + '::' + a.name;
            a.displayPath = 'schema/fields/Obj__c.Field__c';
            a.payload = 'type=Text\nlength=20\n';
            a.hash = MDiffCrypto.sha256Hex(a.payload);
            a.risk = 'MEDIUM';

            MDiffModel.Component c = new MDiffModel.Component();
            c.type = MDiffConstants.TYPE_APEX_CLASS;
            c.name = 'NewClass';
            c.key = c.type + '::' + c.name;
            c.displayPath = 'apex/classes/NewClass.cls';
            c.payload = 'public class NewClass {}';
            c.hash = MDiffCrypto.sha256Hex(c.payload);
            c.risk = 'MEDIUM';

            return new List<MDiffModel.Component>{ a, c };
        }
    }

    @IsTest
    static void bootstrapAndDiff() {
        // Ensure settings record exists for controller calls.
        insert new MDiffSettings__c(Name = 'Default');

        MDiffConfig cfg = MDiffConfig.load();

        MDiffSnapshotService.setScannerForTest(new StubScannerV1());
        Id s1 = MDiffSnapshotService.takeSnapshot('S1', 'MANUAL', cfg);

        MDiffSnapshotService.setScannerForTest(new StubScannerV2());
        Id s2 = MDiffSnapshotService.takeSnapshot('S2', 'MANUAL', cfg);

        Test.startTest();
        MDiffModel.Bootstrap boot = MDiffUiController.bootstrap();
        MDiffModel.DiffResponse dr = MDiffUiController.diff(s1, s2);
        Test.stopTest();

        System.assertNotEquals(null, boot);
        System.assert(dr.changes.size() > 0, 'Should detect changes');
        System.assertEquals(1, dr.addedCount, 'NewClass added');
        System.assertEquals(1, dr.removedCount, 'Trigger removed');
        System.assertEquals(1, dr.modifiedCount, 'Field modified');

        // Detail fetch for the modified field
        MDiffModel.ChangeDetail detail = MDiffUiController.changeDetail(s1, s2, MDiffConstants.TYPE_SCHEMA_FIELD + '::Obj__c.Field__c');
        System.assertNotEquals(null, detail);
        System.assertEquals('MODIFIED', detail.summary.changeType);
    }
}
