import { createFileRoute } from '@tanstack/react-router';
import { JobsPage } from '@/components/placement/student';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/jobs')({ head: () => pageHead('Campus Jobs', 'Search and apply for campus placement jobs and internships.'), component: JobsPage });
