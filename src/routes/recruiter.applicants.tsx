import { createFileRoute } from '@tanstack/react-router';
import { ApplicantsPage } from '@/components/placement/recruiter';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/recruiter/applicants')({ head: () => pageHead('Applicants', 'Review and shortlist campus applicants.'), component: ApplicantsPage });
