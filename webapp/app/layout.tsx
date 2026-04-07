import type { Metadata } from 'next'
import './globals.css'
import Header from '@/components/Header'
import Footer from '@/components/Footer'

export const metadata: Metadata = {
  title: 'Azure PBMM Compliance | Canada Federal Protected B',
  description:
    'Deploy Canada Federal PBMM-compliant Azure infrastructure with pre-built policy definitions, Bicep templates, and automated CI/CD pipelines for ITSG-33 security controls.',
  keywords: ['PBMM', 'Azure', 'Canada', 'Protected B', 'ITSG-33', 'compliance', 'security'],
}

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body className="bg-slate-50 min-h-screen flex flex-col text-slate-900">
        <Header />
        <main className="flex-1">{children}</main>
        <Footer />
      </body>
    </html>
  )
}
