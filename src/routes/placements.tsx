import { createFileRoute } from '@tanstack/react-router';
import { PlacementsPage } from '@/components/placement/public';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/placements')({ head: () => pageHead('Campus Placement Report', 'Explore campus placement statistics, salary packages, and department-wise outcomes.'), component: PlacementsPage });
