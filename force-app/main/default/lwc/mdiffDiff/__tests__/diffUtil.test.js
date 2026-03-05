import { buildUnifiedDiff } from '../diffUtil';

describe('diffUtil', () => {
    it('marks inserts and deletes', () => {
        const beforeText = 'a\ncommon\nend';
        const afterText = 'a\ncommon\nnew\nend';

        const lines = buildUnifiedDiff(beforeText, afterText);
        const joined = lines.map(l => l.text).join('\n');

        expect(joined).toContain('+ new');
        expect(joined).toContain('common');
    });

    it('handles empty inputs', () => {
        const lines = buildUnifiedDiff('', '');
        expect(Array.isArray(lines)).toBe(true);
    });
});
