import type { ApplicationStatus, Role } from './placement-data';

export type CandidateApplication = { id: number; studentId: string; jobId: number; status: ApplicationStatus; date: string; interview: string };
export const initialCandidateApplications: CandidateApplication[] = [
  { id: 1, studentId: 'SP2023001', jobId: 2, status: 'Interview scheduled', date: 'Nov 25, 2026', interview: '2026-12-05T10:00 · Online · Technical interview' },
  { id: 2, studentId: 'SP2023001', jobId: 3, status: 'Shortlisted', date: 'Nov 24, 2026', interview: 'Not scheduled' },
  { id: 3, studentId: 'SP2023001', jobId: 5, status: 'Under review', date: 'Nov 28, 2026', interview: 'Not scheduled' },
  { id: 4, studentId: 'SP2023002', jobId: 2, status: 'Shortlisted', date: 'Nov 26, 2026', interview: 'Not scheduled' },
  { id: 5, studentId: 'SP2023003', jobId: 2, status: 'Under review', date: 'Nov 27, 2026', interview: 'Not scheduled' },
  { id: 6, studentId: 'SP2023004', jobId: 2, status: 'Interview scheduled', date: 'Nov 28, 2026', interview: '2026-12-06T11:00 · Room A203 · Technical interview' },
  { id: 7, studentId: 'SP2023005', jobId: 2, status: 'Under review', date: 'Nov 29, 2026', interview: 'Not scheduled' },
  { id: 8, studentId: 'SP2023006', jobId: 2, status: 'Under review', date: 'Nov 30, 2026', interview: 'Not scheduled' },
  { id: 9, studentId: 'SP2023008', jobId: 1, status: 'Selected', date: 'Nov 20, 2026', interview: 'Completed' },
];
export const applicationStatuses: ApplicationStatus[] = ['Applied', 'Under review', 'Shortlisted', 'Interview scheduled', 'Selected'];
export function resumeError(file: Pick<File, 'name' | 'size'>): string | null {
  if (!/\.(pdf|docx)$/i.test(file.name)) return 'Choose a PDF or DOCX file.';
  if (file.size > 5 * 1024 * 1024) return 'Your resume must be 5 MB or smaller.';
  if (file.size === 0) return 'This file is empty. Choose another resume.';
  return null;
}
export function jobCompany(role: Role, selected: string) { return role === 'Recruiter' ? 'Microsoft' : selected; }
export function visibleCandidates(records: CandidateApplication[], role: Role, companyJobIds: number[]) {
  return role === 'Recruiter' ? records.filter(a => companyJobIds.includes(a.jobId)) : records;
}