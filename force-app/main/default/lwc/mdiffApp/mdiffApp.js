/**
 * App shell for Metadata Diff PR.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0
 */

import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import mdiffAssets from '@salesforce/resourceUrl/mdiffAssets';
import bootstrap from '@salesforce/apex/MDiffUiController.bootstrap';

export default class MdiffApp extends LightningElement {
    @track bootstrap;
    title = 'Metadata Diff PR';
    subtitle = 'PR-style org metadata diffs with root-cause hints';

    get logoUrl() {
        return `${mdiffAssets}/logo.svg`;
    }

    get creditLine() {
        return this.bootstrap?.credit || '';
    }

    connectedCallback() {
        this.load();
    }

    async load() {
        try {
            this.bootstrap = await bootstrap();
        } catch (e) {
            this.bootstrap = null;
            this.toast('Unable to load app', this.readError(e), 'error');
        }
    }

    handleRefresh() {
        this.load();
    }

    handleSettingsSaved() {
        this.toast('Settings saved', 'Changes apply to the next snapshot.', 'success');
        this.load();
    }

    handleOperation(evt) {
        // child components can emit status messages for a consistent UX
        const detail = evt?.detail;
        if (!detail) return;
        this.toast(detail.title, detail.message, detail.variant || 'info');
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    readError(e) {
        if (!e) return 'Unknown error';
        if (Array.isArray(e.body)) return e.body.map(x => x.message).join(', ');
        if (e.body?.message) return e.body.message;
        return e.message || JSON.stringify(e);
    }
}
