/**
 * Minimal, dependency-free line diff for PR-style views.
 * Produces a unified stream of lines with insert/delete markers.
 *
 * This is intentionally small and stable rather than feature-complete.
 */

function splitLines(text) {
    // Normalize line endings.
    return (text || '').replace(/\r\n/g, '\n').replace(/\r/g, '\n').split('\n');
}

// Myers diff (O((N+M)D)) for sequences.
function myers(a, b) {
    const N = a.length;
    const M = b.length;
    const max = N + M;
    const v = new Map();
    v.set(1, 0);
    const trace = [];

    for (let d = 0; d <= max; d++) {
        const vSnapshot = new Map(v);
        trace.push(vSnapshot);

        for (let k = -d; k <= d; k += 2) {
            let x;
            if (k === -d || (k !== d && (v.get(k - 1) ?? 0) < (v.get(k + 1) ?? 0))) {
                x = v.get(k + 1) ?? 0; // insertion
            } else {
                x = (v.get(k - 1) ?? 0) + 1; // deletion
            }
            let y = x - k;

            while (x < N && y < M && a[x] === b[y]) {
                x++; y++;
            }
            v.set(k, x);

            if (x >= N && y >= M) {
                return { trace, d };
            }
        }
    }
    return { trace, d: max };
}

function backtrack(a, b, trace) {
    let x = a.length;
    let y = b.length;
    const edits = [];

    for (let d = trace.length - 1; d >= 0; d--) {
        const v = trace[d];
        const k = x - y;

        let prevK;
        if (k === -d || (k !== d && (v.get(k - 1) ?? 0) < (v.get(k + 1) ?? 0))) {
            prevK = k + 1;
        } else {
            prevK = k - 1;
        }

        const prevX = v.get(prevK) ?? 0;
        const prevY = prevX - prevK;

        while (x > prevX && y > prevY) {
            edits.push({ op: 'equal', line: a[x - 1] });
            x--; y--;
        }

        if (d === 0) break;

        if (x === prevX) {
            edits.push({ op: 'insert', line: b[y - 1] });
            y--;
        } else {
            edits.push({ op: 'delete', line: a[x - 1] });
            x--;
        }
    }

    return edits.reverse();
}

export function buildUnifiedDiff(beforeText, afterText) {
    const a = splitLines(beforeText);
    const b = splitLines(afterText);

    const { trace } = myers(a, b);
    const edits = backtrack(a, b, trace);

    const out = [];
    let beforeLine = 1;
    let afterLine = 1;
    let id = 0;

    for (const e of edits) {
        const row = { id: `l${id++}`, text: e.line };
        if (e.op === 'equal') {
            row.beforeLine = beforeLine++;
            row.afterLine = afterLine++;
            row.cssClass = 'mdiff-diffline';
        } else if (e.op === 'insert') {
            row.beforeLine = '';
            row.afterLine = afterLine++;
            row.cssClass = 'mdiff-diffline mdiff-add';
            row.text = '+ ' + row.text;
        } else if (e.op === 'delete') {
            row.beforeLine = beforeLine++;
            row.afterLine = '';
            row.cssClass = 'mdiff-diffline mdiff-del';
            row.text = '- ' + row.text;
        }
        out.push(row);
    }

    // Cap rendering to protect the UI for very large payloads.
    const maxLines = 1200;
    if (out.length > maxLines) {
        return out.slice(0, maxLines).concat([{
            id: `l${id++}`,
            beforeLine: '',
            afterLine: '',
            text: '… diff truncated for UI safety …',
            cssClass: 'mdiff-diffline'
        }]);
    }

    return out;
}
