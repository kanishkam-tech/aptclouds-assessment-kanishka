Configurator rules: 1.RAM must be at least 2 × vCPU; 2.Enterprise support requires Managed Security with WAF; 3.Backup becomes required when Storage is over 1,000 GB; 4.HDD is hidden when vCPU ≥ 8; 5.Support defaults to Standard and is read-only for bundles under 4 vCPU.

Created  rule 2nd and 3rd and tested successfully.
Created the rules on bundle scope.
Assign required product and attribute values according to the requirements.
For rule 1,4,5 <= and > sign are not available, which is a limit of Configuration rules and needed CML which I haven't learnt yet, so skipped it for now.
Proofs of rules 2,3 are added in ScreenShots: 
rule 2: docs\screenshots\Backup becomes required when Storage is over 1,000 GB.png
rule 3: docs\screenshots\Enterprise support requires Managed Security with WAF.png