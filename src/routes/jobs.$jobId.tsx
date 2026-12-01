import { createFileRoute } from '@tanstack/react-router';
import { JobDetailsPage } from '@/components/placement/job-details';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/jobs/$jobId')({ head: () => pageHead('Job Details', 'Role details, eligibility, and application status.'), component: JobDetailsRoute });
function JobDetailsRoute() { const { jobId } = Route.useParams(); return <JobDetailsPage jobId={jobId} />; }
