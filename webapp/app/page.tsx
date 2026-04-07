import Link from 'next/link'
import { USE_CASES, CATEGORY_COLORS, CATEGORY_ICONS, DIFFICULTY_COLORS } from '@/lib/use-cases'

const GITHUB_URL = 'https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance'

export default function HomePage() {
  return (
    <div>
      {/* ── Hero ──────────────────────────────────────────────────────────── */}
      <section
        style={{ background: 'linear-gradient(135deg, #1c3f6e 0%, #0d2240 100%)' }}
        className="text-white py-20 px-4"
      >
        <div className="max-w-5xl mx-auto text-center">
          <div className="inline-flex items-center gap-2 bg-white/10 rounded-full px-4 py-1.5 text-sm mb-7 font-medium">
            <span className="w-2 h-2 rounded-full bg-green-400 animate-pulse" />
            PBMM Compliant · ITSG-33 Aligned · Canada Regions Only
          </div>
          <h1 className="text-4xl md:text-5xl font-bold mb-5 leading-tight tracking-tight">
            Deploy PBMM-Compliant<br />
            <span style={{ color: '#f87171' }}>Azure Infrastructure</span>
          </h1>
          <p className="text-blue-100 text-lg mb-10 max-w-2xl mx-auto leading-relaxed">
            Production-ready Azure Policy definitions, Bicep templates, and CI/CD pipelines for
            Canada Federal Protected B, Medium Integrity, Medium Availability compliance.
          </p>
          <div className="flex flex-wrap gap-4 justify-center">
            <Link
              href="/use-cases/"
              className="bg-red-600 hover:bg-red-700 text-white px-7 py-3 rounded-lg font-semibold transition-colors text-base shadow"
            >
              Browse Use Cases →
            </Link>
            <a
              href={GITHUB_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="bg-white/10 hover:bg-white/20 text-white px-7 py-3 rounded-lg font-semibold transition-colors text-base"
            >
              View on GitHub
            </a>
          </div>
        </div>
      </section>

      {/* ── Stats bar ─────────────────────────────────────────────────────── */}
      <section className="bg-white border-b border-slate-200">
        <div className="max-w-5xl mx-auto px-4 py-7 grid grid-cols-2 md:grid-cols-4 divide-x divide-slate-100 text-center">
          {[
            { value: '5', label: 'Custom Azure Policies' },
            { value: '185+', label: 'ITSG-33 Controls Mapped' },
            { value: '4', label: 'Use-Case Templates' },
            { value: '2', label: 'Canada Azure Regions' },
          ].map((s) => (
            <div key={s.label} className="px-4 py-2">
              <div className="text-3xl font-bold text-blue-900">{s.value}</div>
              <div className="text-sm text-slate-500 mt-1">{s.label}</div>
            </div>
          ))}
        </div>
      </section>

      {/* ── What is PBMM ──────────────────────────────────────────────────── */}
      <section className="max-w-5xl mx-auto px-4 py-14">
        <div className="grid md:grid-cols-2 gap-10 items-center">
          <div>
            <h2 className="text-2xl font-bold text-slate-900 mb-4">What is PBMM?</h2>
            <p className="text-slate-600 mb-4 leading-relaxed">
              <strong className="text-slate-800">Protected B, Medium Integrity, Medium Availability (PBMM)</strong> is
              the Canadian federal government's security classification for cloud services that handle
              sensitive data. It is grounded in the{' '}
              <a
                href="https://www.cyber.gc.ca/en/guidance/it-security-risk-management-lifecycle-approach-itsg-33"
                target="_blank"
                rel="noopener noreferrer"
                className="text-blue-700 hover:underline"
              >
                ITSG-33 security control catalogue
              </a>
              .
            </p>
            <p className="text-slate-600 mb-5 leading-relaxed">
              Federal departments, crown corporations, and government partners running workloads in
              Azure must satisfy PBMM to receive Authority to Operate (ATO). This repository provides
              the policy definitions, infrastructure templates, and deployment automation needed to
              meet those requirements.
            </p>
            <a
              href="https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/cloud-services/government-canada-security-control-profile-cloud-based-it-services.html"
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1 text-blue-700 hover:underline text-sm font-medium"
            >
              Official GC PBMM Control Profile →
            </a>
          </div>
          <div className="grid grid-cols-2 gap-3">
            {[
              { icon: '🔐', title: 'Protected B', desc: 'Sensitive government data classification' },
              { icon: '🛡️', title: 'Medium Integrity', desc: 'Data must not be modified without authorization' },
              { icon: '⚡', title: 'Medium Availability', desc: 'Services must remain reliably accessible' },
              { icon: '🇨🇦', title: 'Canada Regions', desc: 'Data sovereignty — stay in canadacentral / canadaeast' },
            ].map((item) => (
              <div
                key={item.title}
                className="bg-white rounded-xl p-5 border border-slate-200 shadow-sm"
              >
                <div className="text-2xl mb-2">{item.icon}</div>
                <div className="font-semibold text-slate-800 text-sm">{item.title}</div>
                <div className="text-xs text-slate-500 mt-1 leading-relaxed">{item.desc}</div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ── Use Cases ─────────────────────────────────────────────────────── */}
      <section className="bg-white border-t border-slate-200">
        <div className="max-w-5xl mx-auto px-4 py-14">
          <div className="flex items-end justify-between mb-8">
            <div>
              <h2 className="text-2xl font-bold text-slate-900">Ready-to-Deploy Use Cases</h2>
              <p className="text-slate-500 mt-1 text-sm">
                PBMM-compliant Bicep templates for the most common Azure workload patterns
              </p>
            </div>
            <Link href="/use-cases/" className="text-blue-700 hover:underline text-sm font-medium hidden md:block">
              View all →
            </Link>
          </div>

          <div className="grid md:grid-cols-2 gap-5">
            {USE_CASES.map((uc) => (
              <Link
                key={uc.id}
                href={`/use-cases/${uc.id}/`}
                className="group block bg-white border border-slate-200 rounded-xl p-6 hover:border-blue-400 hover:shadow-md transition-all"
              >
                <div className="flex items-start justify-between mb-4">
                  <span className="text-3xl">{CATEGORY_ICONS[uc.category]}</span>
                  <div className="flex gap-2">
                    <span className={`text-xs font-medium px-2 py-0.5 rounded-full ${CATEGORY_COLORS[uc.category]}`}>
                      {uc.categoryLabel}
                    </span>
                    <span className={`text-xs font-medium px-2 py-0.5 rounded-full ${DIFFICULTY_COLORS[uc.difficulty]}`}>
                      {uc.difficulty}
                    </span>
                  </div>
                </div>
                <h3 className="font-bold text-slate-900 group-hover:text-blue-700 transition-colors mb-2">
                  {uc.title}
                </h3>
                <p className="text-slate-500 text-sm line-clamp-2 mb-4 leading-relaxed">
                  {uc.shortDescription}
                </p>
                <div className="flex items-center justify-between text-xs text-slate-400 pt-3 border-t border-slate-100">
                  <span>{uc.services.length} Azure services</span>
                  <span>{uc.pbmmControls.length} PBMM controls</span>
                  <span className="text-slate-500">⏱ {uc.deployTime}</span>
                </div>
              </Link>
            ))}
          </div>
        </div>
      </section>

      {/* ── What's included ───────────────────────────────────────────────── */}
      <section className="max-w-5xl mx-auto px-4 py-14">
        <h2 className="text-2xl font-bold text-slate-900 mb-8">What's Included</h2>
        <div className="grid md:grid-cols-3 gap-5">
          {[
            {
              icon: '📋',
              title: 'Azure Policy Definitions',
              desc: '5 custom policy definitions covering network segmentation, data residency, encryption, Key Vault security, and backup requirements.',
              link: `${GITHUB_URL}/tree/main/custom-policies`,
              linkLabel: 'View policies →',
            },
            {
              icon: '🏗️',
              title: 'Bicep Templates',
              desc: 'Infrastructure-as-Code templates for 4 common workload patterns, each pre-configured for PBMM compliance.',
              link: `${GITHUB_URL}/tree/main/bicep`,
              linkLabel: 'View templates →',
            },
            {
              icon: '⚙️',
              title: 'CI/CD Pipelines',
              desc: 'GitHub Actions workflows that validate, deploy, and verify PBMM policies automatically on every merge to main.',
              link: `${GITHUB_URL}/tree/main/.github/workflows`,
              linkLabel: 'View workflows →',
            },
          ].map((item) => (
            <div key={item.title} className="bg-white border border-slate-200 rounded-xl p-6 shadow-sm">
              <div className="text-3xl mb-3">{item.icon}</div>
              <h3 className="font-bold text-slate-900 mb-2">{item.title}</h3>
              <p className="text-slate-500 text-sm mb-4 leading-relaxed">{item.desc}</p>
              <a
                href={item.link}
                target="_blank"
                rel="noopener noreferrer"
                className="text-blue-700 hover:underline text-sm font-medium"
              >
                {item.linkLabel}
              </a>
            </div>
          ))}
        </div>
      </section>

      {/* ── Quick Start ───────────────────────────────────────────────────── */}
      <section className="bg-slate-900 py-14 px-4">
        <div className="max-w-3xl mx-auto">
          <h2 className="text-xl font-bold text-white mb-6">Quick Start — 30 Minutes to PBMM Compliance</h2>
          <div className="rounded-xl overflow-hidden border border-slate-700">
            <div className="bg-slate-800 px-4 py-2 text-xs text-slate-400 font-mono flex gap-4">
              <span className="text-slate-200">PowerShell</span>
            </div>
            <pre className="bg-slate-900 p-5 text-sm font-mono overflow-x-auto text-slate-300 leading-relaxed">
              <span className="text-slate-500"># 1. Clone the repository{'\n'}</span>
              <span className="text-green-400">git clone https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance.git{'\n'}</span>
              <span className="text-green-400">cd azure-pbmm-compliance{'\n\n'}</span>
              <span className="text-slate-500"># 2. Deploy all PBMM policies to your subscription{'\n'}</span>
              <span className="text-white">.\Deploy-PBMMPolicies.ps1 `{'\n'}</span>
              <span className="text-white">    -TargetScope Subscription `{'\n'}</span>
              <span className="text-white">    -TargetId "YOUR_SUBSCRIPTION_ID" `{'\n'}</span>
              <span className="text-white">    -LogAnalyticsWorkspaceId "YOUR_WORKSPACE_ID" `{'\n'}</span>
              <span className="text-white">    -AssignPolicies{'\n\n'}</span>
              <span className="text-slate-500"># 3. Deploy a use-case (e.g. Government Web Portal){'\n'}</span>
              <span className="text-white">az group create --name pbmm-portal-rg --location canadacentral{'\n'}</span>
              <span className="text-white">az deployment group create \{'\n'}</span>
              <span className="text-white">    --resource-group pbmm-portal-rg \{'\n'}</span>
              <span className="text-white">    --template-file bicep/use-cases/01-gov-web-portal/main.bicep</span>
            </pre>
          </div>
          <p className="text-slate-400 text-sm mt-4">
            See{' '}
            <a
              href={`${GITHUB_URL}/blob/main/QUICKSTART.md`}
              target="_blank"
              rel="noopener noreferrer"
              className="text-blue-400 hover:underline"
            >
              QUICKSTART.md
            </a>{' '}
            for the full step-by-step guide including prerequisites and validation steps.
          </p>
        </div>
      </section>
    </div>
  )
}
