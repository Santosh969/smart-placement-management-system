import { createFileRoute } from '@tanstack/react-router';
import { ManageCompanies } from '@/components/placement/admin';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/admin/companies')({ head: () => pageHead('Manage Companies', 'Manage campus recruiting partners and company details.'), component: ManageCompanies });
