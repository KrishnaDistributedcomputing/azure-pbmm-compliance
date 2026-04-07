export default function Footer() {
  return (
    <footer className="bg-slate-800 text-slate-300 py-10 mt-16">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex flex-col md:flex-row items-start md:items-center justify-between gap-6">
          <div className="flex items-center gap-3">
            <span className="text-3xl select-none" aria-hidden="true">🍁</span>
            <div>
              <div className="font-semibold text-white">Azure PBMM Compliance</div>
              <div className="text-xs text-slate-400 mt-0.5">Open Source · MIT License</div>
            </div>
          </div>

          <div className="grid grid-cols-2 md:grid-cols-3 gap-6 text-sm">
            <div>
              <div className="font-semibold text-white mb-2">Resources</div>
              <ul className="space-y-1">
                <li>
                  <a
                    href="https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="hover:text-white transition-colors"
                  >
                    GitHub Repository
                  </a>
                </li>
                <li>
                  <a
                    href="https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance/blob/main/QUICKSTART.md"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="hover:text-white transition-colors"
                  >
                    Quick Start Guide
                  </a>
                </li>
                <li>
                  <a
                    href="https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance/blob/main/COMPLIANCE-MAPPING.md"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="hover:text-white transition-colors"
                  >
                    Compliance Mapping
                  </a>
                </li>
              </ul>
            </div>
            <div>
              <div className="font-semibold text-white mb-2">Guides</div>
              <ul className="space-y-1">
                <li>
                  <a
                    href="https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance/blob/main/GREENFIELD-DEPLOYMENT.md"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="hover:text-white transition-colors"
                  >
                    Greenfield Deployment
                  </a>
                </li>
                <li>
                  <a
                    href="https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance/blob/main/BROWNFIELD-DEPLOYMENT.md"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="hover:text-white transition-colors"
                  >
                    Brownfield Deployment
                  </a>
                </li>
              </ul>
            </div>
            <div>
              <div className="font-semibold text-white mb-2">Official</div>
              <ul className="space-y-1">
                <li>
                  <a
                    href="https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/cloud-services/government-canada-security-control-profile-cloud-based-it-services.html"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="hover:text-white transition-colors"
                  >
                    GC PBMM Profile
                  </a>
                </li>
                <li>
                  <a
                    href="https://www.cyber.gc.ca/en/guidance/it-security-risk-management-lifecycle-approach-itsg-33"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="hover:text-white transition-colors"
                  >
                    ITSG-33 Catalogue
                  </a>
                </li>
              </ul>
            </div>
          </div>
        </div>

        <div className="border-t border-slate-700 mt-8 pt-6 text-xs text-slate-500 text-center">
          This project is not affiliated with or endorsed by the Government of Canada or Microsoft.
          Use in production environments should be reviewed by your security and compliance team.
        </div>
      </div>
    </footer>
  )
}
