import { createFileRoute } from '@tanstack/react-router';
import { InterviewSchedule } from '@/components/placement/interviews';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/admin/interviews')({ head: () => pageHead('Interview Schedule', 'Schedule and manage campus recruitment rounds.'), component: () => <InterviewSchedule role="Admin" /> });
