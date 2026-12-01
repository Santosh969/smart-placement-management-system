export type Role = 'Student' | 'Admin' | 'Recruiter';
export type ApplicationStatus = 'Applied' | 'Under review' | 'Shortlisted' | 'Interview scheduled' | 'Selected';
export type Job = { id: number; company: string; title: string; salary: string; location: string; skills: string[]; cgpa: number; backlogs: number; type: string; deadline: string; description: string };
export type Company = { id: number; name: string; industry: string; location: string; email: string; description: string };
export type Application = { id: number; jobId: number; status: ApplicationStatus; date: string; interview: string };
export const initialJobs: Job[] = [
 { id: 1, company: 'Google', title: 'Software Engineer', salary: '18–24 LPA', location: 'Bengaluru', skills: ['DSA', 'Python', 'Java'], cgpa: 8, backlogs: 0, type: 'Full-time', deadline: 'Dec 15, 2026', description: 'Build scalable products and solve complex engineering challenges alongside the Google engineering team.' },
 { id: 2, company: 'Microsoft', title: 'Associate Software Engineer', salary: '16–20 LPA', location: 'Hyderabad', skills: ['C++', 'DSA', 'Azure'], cgpa: 7.5, backlogs: 0, type: 'Full-time', deadline: 'Dec 18, 2026', description: 'Develop cloud-first applications and collaborate with global teams to create meaningful software.' },
 { id: 3, company: 'TCS', title: 'Graduate Engineer Trainee', salary: '7–9 LPA', location: 'Pune', skills: ['Java', 'SQL', 'Aptitude'], cgpa: 6.5, backlogs: 0, type: 'Full-time', deadline: 'Dec 20, 2026', description: 'Start your technology career with hands-on training, client projects, and a structured mentorship programme.' },
 { id: 4, company: 'Infosys', title: 'Systems Engineer', salary: '6–8 LPA', location: 'Bengaluru', skills: ['Python', 'SQL', 'OOP'], cgpa: 6, backlogs: 0, type: 'Full-time', deadline: 'Dec 22, 2026', description: 'Join enterprise digital transformation projects and develop your technical expertise across industries.' },
 { id: 5, company: 'Amazon', title: 'Software Development Intern', salary: '60,000 / month', location: 'Bengaluru', skills: ['DSA', 'Java', 'C++'], cgpa: 7.5, backlogs: 0, type: 'Internship', deadline: 'Dec 12, 2026', description: 'Work on real customer problems with an experienced software development team during a six-month internship.' },
 { id: 6, company: 'Deloitte', title: 'Technology Analyst', salary: '8–10 LPA', location: 'Mumbai', skills: ['SQL', 'Analytics', 'Python'], cgpa: 7, backlogs: 0, type: 'Full-time', deadline: 'Dec 24, 2026', description: 'Help clients solve technology challenges through data analysis, consulting, and digital solutions.' },
];
export const initialCompanies: Company[] = [
 { id: 1, name: 'Google', industry: 'Technology', location: 'Bengaluru', email: 'campus@example.com', description: 'Building products that help billions of people find information and connect.' },
 { id: 2, name: 'Microsoft', industry: 'Technology', location: 'Hyderabad', email: 'recruitment@example.com', description: 'Empowering every person and organization on the planet to achieve more.' },
 { id: 3, name: 'TCS', industry: 'IT Services', location: 'Pune', email: 'talent@example.com', description: 'A global leader in IT services, consulting, and business solutions.' },
 { id: 4, name: 'Infosys', industry: 'IT Services', location: 'Bengaluru', email: 'careers@example.com', description: 'Next-generation digital services and consulting for a changing world.' },
 { id: 5, name: 'Amazon', industry: 'Technology', location: 'Bengaluru', email: 'university@example.com', description: 'Innovating on behalf of customers through technology and commerce.' },
 { id: 6, name: 'Deloitte', industry: 'Consulting', location: 'Mumbai', email: 'campus.hiring@example.com', description: 'Making an impact that matters through technology and consulting.' },
];
export const initialApplications: Application[] = [
 { id: 1, jobId: 2, status: 'Interview scheduled', date: 'Nov 25, 2026', interview: 'Dec 05, 2026 · 10:00 AM · Online' },
 { id: 2, jobId: 3, status: 'Shortlisted', date: 'Nov 24, 2026', interview: 'Awaiting interview schedule' },
 { id: 3, jobId: 5, status: 'Under review', date: 'Nov 28, 2026', interview: 'Not scheduled' },
];
export const students = [
 { id: 'SP2023001', name: 'Aarav Sharma', email: 'aarav.sharma@example.com', branch: 'Computer Science', cgpa: 8.6, status: 'Eligible', skills: 'Python, React, Java, SQL' },
 { id: 'SP2023002', name: 'Ananya Patel', email: 'ananya.patel@example.com', branch: 'Information Technology', cgpa: 9.1, status: 'Placed', skills: 'Java, AWS, DSA' },
 { id: 'SP2023003', name: 'Rohan Verma', email: 'rohan.verma@example.com', branch: 'Electronics', cgpa: 8.2, status: 'Eligible', skills: 'Embedded C, Python, IoT' },
 { id: 'SP2023004', name: 'Priya Singh', email: 'priya.singh@example.com', branch: 'Computer Science', cgpa: 8.9, status: 'Placed', skills: 'React, TypeScript, SQL' },
 { id: 'SP2023005', name: 'Aditya Gupta', email: 'aditya.gupta@example.com', branch: 'Mechanical', cgpa: 7.8, status: 'Eligible', skills: 'AutoCAD, SolidWorks' },
 { id: 'SP2023006', name: 'Sneha Iyer', email: 'sneha.iyer@example.com', branch: 'Electrical', cgpa: 8.4, status: 'Eligible', skills: 'MATLAB, Python' },
 { id: 'SP2023007', name: 'Kabir Mehta', email: 'kabir.mehta@example.com', branch: 'Civil', cgpa: 7.2, status: 'Eligible', skills: 'AutoCAD, STAAD Pro' },
 { id: 'SP2023008', name: 'Ishita Rao', email: 'ishita.rao@example.com', branch: 'Information Technology', cgpa: 8.7, status: 'Placed', skills: 'Java, React, MongoDB' },
];
export const initialProfile = { name: 'Aarav Sharma', email: 'aarav.sharma@example.com', phone: '9876543210', college: 'National Institute of Technology, Bhopal', roll: 'SP2023001', branch: 'Computer Science', year: '2027', cgpa: '8.6', tenth: '92.4', twelfth: '88.6', skills: 'Python, React, Java, SQL, Data Structures', backlogs: '0', resume: '' };
export const departments = [{ name: 'CSE', placed: 94 }, { name: 'IT', placed: 91 }, { name: 'ECE', placed: 82 }, { name: 'ME', placed: 76 }, { name: 'EE', placed: 80 }, { name: 'CE', placed: 68 }];
export const initials = (name: string) => name.split(' ').map(n => n[0] ?? '').slice(0, 2).join('');
export function eligibleForJob(job: Pick<Job, 'cgpa' | 'backlogs'>, profile: Pick<typeof initialProfile, 'cgpa' | 'backlogs'>) { return Number(profile.cgpa) >= job.cgpa && Number(profile.backlogs) <= job.backlogs; }
