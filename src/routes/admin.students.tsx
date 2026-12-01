import { createFileRoute } from '@tanstack/react-router';
import { ManageStudents } from '@/components/placement/admin';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/admin/students')({ head: () => pageHead('Manage Students', 'Search, filter, and review student placement profiles.'), component: ManageStudents });
