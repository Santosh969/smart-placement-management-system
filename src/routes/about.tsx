import { createFileRoute } from '@tanstack/react-router';
import { AboutPage } from '@/components/placement/public';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/about')({ head: () => pageHead('About Smart Placement', 'Connecting students, placement teams, and recruiters in one campus community.'), component: AboutPage });
