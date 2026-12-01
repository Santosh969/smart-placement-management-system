import { createFileRoute } from '@tanstack/react-router';
import { InterviewSchedule } from '@/components/placement/interviews';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/recruiter/interviews')({ head: () => pageHead('Interview Schedule', 'Schedule and manage Microsoft campus recruitment rounds.'), component: () => <InterviewSchedule role="Recruiter" /> });
