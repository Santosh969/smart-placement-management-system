import { createFileRoute } from '@tanstack/react-router';
import { ProfilePage } from '@/components/placement/student';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/profile')({ head: () => pageHead('Student Profile', 'Manage your academic details, skills, and resume for campus placements.'), component: ProfilePage });
