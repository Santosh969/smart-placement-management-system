import { createFileRoute } from '@tanstack/react-router';
import { AuthPage } from '@/components/placement/auth';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/register')({ head: () => pageHead('Register', 'Join the Smart Placement campus community and begin your placement journey.'), component: () => <AuthPage register/> });
