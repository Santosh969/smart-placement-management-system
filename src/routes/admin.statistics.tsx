import { createFileRoute } from '@tanstack/react-router';
import { StatisticsPage } from '@/components/placement/admin';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/admin/statistics')({ head: () => pageHead('Placement Statistics', 'Department outcomes and recruitment funnel for the season.'), component: StatisticsPage });
