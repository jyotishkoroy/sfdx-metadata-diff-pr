/**
 * Diff PR viewer and interactions.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0
 */

import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import mdiffAssets from '@salesforce/resourceUrl/mdiffAssets';
import takeSnapshot from '@salesforce/apex/MDiffUiController.takeSnapshot';
import diff from '@salesforce/apex/MDiffUiController.diff';
import changeDetail from '@salesforce/apex/MDiffUiController.changeDetail';
import { buildUnifiedDiff } from './diffUtil';

export default class MdiffDiff extends NavigationMixin(LightningElement) {
    @api snapshots = [];

    @track baseSnapshotId;
    @track compareSnapshotId;

    @track diffResponse;
    @track selectedKey;
    @track selectedDetail;

    @track filterText = '';

    loadingDiff = false;
    loadingDetail = false;
    busy = false;

    get emptyUrl() {
        return `${mdiffAssets}/empty-state.svg`;
    }

    get snapshotOptions() {
        const ss = Array.isArray(this.snapshots) ? this.snapshots : [];
        return ss.map(s => ({
            label: `${s.completedAt ? new Date(s.completedAt).toLocaleString() : 'Pending'} — ${s.label || s.name}`,
            value: s.id
        }));
    }

    get hasBothSnapshots() {
        return !!(this.baseSnapshotId && this.compareSnapshotId);
    }

    get filteredChanges() {
        const all = this.diffResponse?.changes || [];
        const q = (this.filterText || '').trim().toLowerCase();
        if (!q) return all;
        return all.filter(c => (c.displayPath || '').toLowerCase().includes(q));
    }

    get noResults() {
        return this.hasBothSnapshots && !this.loadingDiff && (this.filteredChanges?.length === 0);
    }

    fileRowClass(c) {
        const base = 'mdiff-filerow';
        if (!c) return base;
        return c.key === this.selectedKey ? `${base} selected` : base;
    }

    onBaseChange(e) {
        this.baseSnapshotId = e.detail.value;
        this.reloadDiff();
    }

    onCompareChange(e) {
        this.compareSnapshotId = e.detail.value;
        this.reloadDiff();
    }

    onFilterChange(e) {
        this.filterText = e.target.value;
    }

    async handleTakeSnapshot() {
        this.busy = true;
        try {
            const id = await takeSnapshot({ label: 'Snapshot' });
            this.dispatchEvent(new CustomEvent('operation', { detail: { title: 'Snapshot created', message: `Snapshot ${id} created successfully.`, variant: 'success' } }));
            this.dispatchEvent(new CustomEvent('needsrefresh'));
        } catch (e) {
            this.dispatchEvent(new CustomEvent('operation', { detail: { title: 'Snapshot failed', message: this.readError(e), variant: 'error' } }));
        } finally {
            this.busy = false;
        }
    }

    async reloadDiff() {
        this.selectedKey = null;
        this.selectedDetail = null;

        if (!this.hasBothSnapshots) {
            this.diffResponse = null;
            return;
        }

        this.loadingDiff = true;
        try {
            this.diffResponse = await diff({ baseSnapshotId: this.baseSnapshotId, compareSnapshotId: this.compareSnapshotId });
        } catch (e) {
            this.diffResponse = null;
            this.dispatchEvent(new CustomEvent('operation', { detail: { title: 'Diff failed', message: this.readError(e), variant: 'error' } }));
        } finally {
            this.loadingDiff = false;
        }
    }

    async selectChange(e) {
        const key = e.currentTarget.dataset.key;
        this.selectedKey = key;
        this.loadingDetail = true;
        this.selectedDetail = null;

        try {
            const d = await changeDetail({ baseSnapshotId: this.baseSnapshotId, compareSnapshotId: this.compareSnapshotId, componentKey: key });
            this.selectedDetail = d;
        } catch (err) {
            this.dispatchEvent(new CustomEvent('operation', { detail: { title: 'Load failed', message: this.readError(err), variant: 'error' } }));
        } finally {
            this.loadingDetail = false;
        }
    }

    get diffLines() {
        if (!this.selectedDetail) return null;
        const before = this.selectedDetail?.beforeItem?.payload;
        const after = this.selectedDetail?.afterItem?.payload;
        if (before == null && after == null) return null;
        return buildUnifiedDiff(before || '', after || '');
    }

    get hasStoredFile() {
        const b = this.selectedDetail?.beforeItem?.contentDocumentId;
        const a = this.selectedDetail?.afterItem?.contentDocumentId;
        return !!(b || a);
    }

    openStoredFile() {
        const docId = this.selectedDetail?.afterItem?.contentDocumentId || this.selectedDetail?.beforeItem?.contentDocumentId;
        if (!docId) return;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: docId,
                objectApiName: 'ContentDocument',
                actionName: 'view'
            }
        });
    }

    get auditMatches() {
        return this.selectedDetail?.attribution?.matches || null;
    }

    get deploymentWindows() {
        const w = this.selectedDetail?.attribution?.windows || [];
        return w.length ? w : null;
    }

    get attributionNote() {
        return this.selectedDetail?.attribution?.note || null;
    }

    readError(e) {
        if (!e) return 'Unknown error';
        if (Array.isArray(e.body)) return e.body.map(x => x.message).join(', ');
        if (e.body?.message) return e.body.message;
        return e.message || JSON.stringify(e);
    }
}
