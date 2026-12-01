import { createFileRoute } from '@tanstack/react-router';
import { InterviewSchedule } from '@/components/placement/interviews';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/interviews')({ head: () => pageHead('Interview Schedule', 'Upcoming campus interviews and recruitment rounds.'), component: () => <InterviewSchedule /> });
