import { describe, expect, it } from 'vitest';
import { eligibleForJob } from '@/lib/placement-data';
describe('job eligibility', () => {
 it('allows a student meeting the minimum CGPA with no backlogs', () => expect(eligibleForJob({ cgpa: 8, backlogs: 0 }, { cgpa: '8.0', backlogs: '0' })).toBe(true));
 it('blocks a student below the minimum CGPA', () => expect(eligibleForJob({ cgpa: 8, backlogs: 0 }, { cgpa: '7.9', backlogs: '0' })).toBe(false));
 it('blocks a student with active backlogs', () => expect(eligibleForJob({ cgpa: 7, backlogs: 0 }, { cgpa: '9', backlogs: '1' })).toBe(false));
});
