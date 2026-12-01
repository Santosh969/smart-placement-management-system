import { createFileRoute } from '@tanstack/react-router';
import { RecruiterDashboard } from '@/components/placement/recruiter';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/recruiter/')({ head: () => pageHead('Recruiter Dashboard', 'Review posted jobs, applicants, and shortlisted campus candidates.'), component: RecruiterDashboard });
