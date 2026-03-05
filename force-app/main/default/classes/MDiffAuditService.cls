/**
 * Setup Audit Trail correlation and deployment window heuristics.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
public with sharing class MDiffAuditService {

    public class AuditResult {
        public List<MDiffModel.AuditEntry> entries = new List<MDiffModel.AuditEntry>();
        public List<MDiffModel.DeploymentWindow> windows = new List<MDiffModel.DeploymentWindow>();
        public String note;
    }

    public static AuditResult getAuditBetween(Datetime startInclusive, Datetime endExclusive, Integer limitSize) {
        AuditResult r = new AuditResult();
        if (startInclusive == null || endExclusive == null) return r;

        Integer lim = (limitSize == null || limitSize <= 0) ? 200 : Math.min(limitSize, 2000);

        try {
            // Use dynamic SOQL to remain resilient across org feature variations.
            String startLit = startInclusive.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
            String endLit   = endExclusive.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');

            String soql =
                'SELECT Action, CreatedBy.Name, CreatedDate, Display ' +
                'FROM SetupAuditTrail ' +
                'WHERE CreatedDate >= ' + startLit + ' AND CreatedDate < ' + endLit + ' ' +
                'ORDER BY CreatedDate ASC ' +
                'LIMIT ' + lim;

            List<SObject> rows = Database.query(soql);

            for (SObject sat : rows) {
                MDiffModel.AuditEntry e = new MDiffModel.AuditEntry();
                e.createdDate = (Datetime)sat.get('CreatedDate');

                SObject cb = sat.getSObject('CreatedBy');
                e.createdBy = (cb == null) ? null : (String)cb.get('Name');

                e.action = (String)sat.get('Action');
                e.display = (String)sat.get('Display');
                r.entries.add(e);
            }

            r.windows = buildDeploymentWindows(r.entries);
            return r;
        } catch (Exception ex) {
            r.note = 'Setup Audit Trail not accessible in this context: ' + ex.getMessage();
            return r;
        }
    }

    public static MDiffModel.Attribution attribute(String componentKey, String componentName, String componentType, Datetime startInclusive, Datetime endExclusive) {
        MDiffModel.Attribution a = new MDiffModel.Attribution();
        AuditResult r = getAuditBetween(startInclusive, endExclusive, 500);
        a.windows = r.windows;
        a.note = r.note;

        if (r.entries.isEmpty() || String.isBlank(componentName)) return a;

        Set<String> tokens = new Set<String>();
        tokens.add(componentName.toLowerCase());
        for (String t : componentName.toLowerCase().split('[^a-z0-9_]+')) {
            if (t != null && t.length() >= 4) tokens.add(t);
        }

        List<ScoredAudit> scored = new List<ScoredAudit>();
        for (MDiffModel.AuditEntry e : r.entries) {
            String hay = ((e.display == null) ? '' : e.display) + ' ' + ((e.action == null) ? '' : e.action);
            String h = hay.toLowerCase();

            Integer score = 0;
            for (String t : tokens) {
                if (h.contains(t)) score += 2;
            }
            if (score > 0) scored.add(new ScoredAudit(e, score));
        }

        scored.sort();
        Integer take = Math.min(5, scored.size());
        for (Integer i = 0; i < take; i++) {
            a.matches.add(scored[i].entry);
        }
        return a;
    }

    private class ScoredAudit implements Comparable {
        public MDiffModel.AuditEntry entry;
        public Integer score;
        public ScoredAudit(MDiffModel.AuditEntry e, Integer s) { entry = e; score = s; }
        public Integer compareTo(Object o) {
            ScoredAudit other = (ScoredAudit)o;
            if (other.score != score) return other.score - score;
            if (entry.createdDate == null || other.entry.createdDate == null) return 0;
            return entry.createdDate.getTime() < other.entry.createdDate.getTime() ? -1 : 1;
        }
    }

    private static List<MDiffModel.DeploymentWindow> buildDeploymentWindows(List<MDiffModel.AuditEntry> entries) {
        List<MDiffModel.DeploymentWindow> out = new List<MDiffModel.DeploymentWindow>();
        if (entries == null || entries.isEmpty()) return out;

        Set<String> keywords = new Set<String>{
            'deploy', 'deployment', 'change set', 'changeset', 'inbound change set', 'outbound change set',
            'installed package', 'package install', 'unlocked package', 'package version', 'metadata api'
        };

        List<MDiffModel.AuditEntry> candidates = new List<MDiffModel.AuditEntry>();
        for (MDiffModel.AuditEntry e : entries) {
            String s = ((e.action == null) ? '' : e.action) + ' ' + ((e.display == null) ? '' : e.display);
            String sl = s.toLowerCase();
            Boolean hit = false;
            for (String k : keywords) {
                if (sl.contains(k)) { hit = true; break; }
            }
            if (hit) candidates.add(e);
        }
        if (candidates.isEmpty()) return out;

        Datetime wStart = candidates[0].createdDate;
        Datetime wEnd = candidates[0].createdDate;
        Integer wCount = 0;

        for (MDiffModel.AuditEntry e : candidates) {
            if (wStart == null) {
                wStart = e.createdDate;
                wEnd = e.createdDate;
                wCount = 1;
                continue;
            }

            Long gapMs = (e.createdDate.getTime() - wEnd.getTime());
            if (gapMs <= 5 * 60 * 1000) {
                wEnd = e.createdDate;
                wCount++;
            } else {
                out.add(makeWindow(wStart, wEnd, wCount));
                wStart = e.createdDate;
                wEnd = e.createdDate;
                wCount = 1;
            }
        }
        out.add(makeWindow(wStart, wEnd, wCount));
        return out;
    }

    private static MDiffModel.DeploymentWindow makeWindow(Datetime start, Datetime end, Integer count) {
        MDiffModel.DeploymentWindow w = new MDiffModel.DeploymentWindow();
        w.start = start;
        w.end = end;
        w.eventCount = count;
        w.label = 'Deployment-like activity';
        return w;
    }
}
