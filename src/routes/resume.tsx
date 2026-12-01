import { createFileRoute } from '@tanstack/react-router';
import { ResumePage } from '@/components/placement/resume';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/resume')({ head: () => pageHead('My Resume', 'Upload and manage your resume for campus recruiters.'), component: ResumePage });
