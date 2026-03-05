/**
 * Settings editor for retention, scope and scheduling.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0
 */

import { LightningElement, api, track } from 'lwc';
import saveSettings from '@salesforce/apex/MDiffUiController.saveSettings';

export default class MdiffSettings extends LightningElement {
    _settings;
    @track local = {};
    saving = false;
    hint = 'Configure tracking scope, retention, and scheduling. Changes apply to the next snapshot.';

    @api
    set settings(value) {
        this._settings = value;
        this.clone();
    }
    get settings() {
        return this._settings;
    }

    clone() {
        const s = this._settings || {};
        this.local = {
            retentionDays: s.retentionDays ?? 30,
            enableScheduled: s.enableScheduled ?? false,
            cronExpression: s.cronExpression ?? '0 15 2 * * ?',
            trackSchema: s.trackSchema ?? true,
            trackApex: s.trackApex ?? true,
            trackVisualforce: s.trackVisualforce ?? false,
            trackFlows: s.trackFlows ?? true,
            maxPerFamily: s.maxPerFamily ?? 2000,
            storeLargePayloadsAsFiles: s.storeLargePayloadsAsFiles ?? false,
            includeManagedPackages: s.includeManagedPackages ?? false,
            apiVersion: s.apiVersion ?? '60.0'
        };
    }

    onCheckbox(e) {
        const f = e.target.dataset.field;
        this.local = { ...this.local, [f]: e.target.checked };
    }

    onText(e) {
        const f = e.target.dataset.field;
        this.local = { ...this.local, [f]: e.target.value };
    }

    onNumber(e) {
        const f = e.target.dataset.field;
        const n = Number(e.target.value);
        this.local = { ...this.local, [f]: Number.isFinite(n) ? n : null };
    }

    async save() {
        this.saving = true;
        try {
            await saveSettings({ dto: this.local });
            this.dispatchEvent(new CustomEvent('settingssaved'));
        } finally {
            this.saving = false;
        }
    }
}
