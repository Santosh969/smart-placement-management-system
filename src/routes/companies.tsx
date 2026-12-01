import { createFileRoute } from '@tanstack/react-router';
import { CompaniesPage } from '@/components/placement/public';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/companies')({ head: () => pageHead('Recruiting Companies', 'Meet our campus recruiting partners and discover their open opportunities.'), component: CompaniesPage });
