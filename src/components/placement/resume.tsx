import { useRef, useState } from 'react';
import { Link } from '@tanstack/react-router';
import { UploadCloud, FileText, Download, Eye, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { AppShell, PageHeading } from './shell';
import { usePlacement } from './store';

export function ResumeUpload() {
  const { profile, resumeFile, resumeUrl, uploadResume, removeResume } = usePlacement();
  const input = useRef<HTMLInputElement>(null);
  const [dragging, setDragging] = useState(false);
  return <div className="space-y-5">
    <div className={`upload-area ${dragging ? 'border-primary bg-accent' : ''}`} onDragOver={e => { e.preventDefault(); setDragging(true); }} onDragLeave={() => setDragging(false)} onDrop={e => { e.preventDefault(); setDragging(false); const file = e.dataTransfer.files[0]; if (file) uploadResume(file); }}>
      <UploadCloud size={32}/><h2 className="font-bold text-base">{profile.resume || 'Upload your resume'}</h2><p>PDF or DOCX · Maximum 5 MB</p>
      <input ref={input} type="file" aria-label="Resume file" accept=".pdf,.docx" className="sr-only" onChange={e => { const file = e.target.files?.[0]; if (file) uploadResume(file); e.target.value = ''; }}/>
      <Button variant="outline" type="button" onClick={() => input.current?.click()}><FileText/>{profile.resume ? 'Replace resume' : 'Choose file'}</Button>
    </div>
    {resumeFile && <div className="flex flex-wrap items-center gap-3 border-b border-border pb-5"><FileText className="text-primary"/><div className="flex-1 min-w-0"><strong className="text-sm break-words">{resumeFile.name}</strong><p className="text-xs text-muted-foreground mt-1">{(resumeFile.size / 1024).toFixed(1)} KB</p></div>{resumeUrl && <><Button asChild size="sm" variant="outline"><a href={resumeUrl} download={resumeFile.name}><Download/>Download</a></Button>{/\.pdf$/i.test(resumeFile.name) && <Button asChild size="sm" variant="outline"><a href={resumeUrl} target="_blank" rel="noreferrer"><Eye/>Preview</a></Button>}</>}<Button type="button" size="icon" variant="ghost" aria-label="Remove resume" title="Remove resume" onClick={removeResume}><Trash2 className="text-destructive"/></Button></div>}
  </div>;
}
export function ResumePage() { return <AppShell><PageHeading title="My resume" description="Your latest experience, projects, and achievements." action={<Button asChild variant="outline"><Link to="/profile">Academic details</Link></Button>}/><ResumeUpload/></AppShell>; }