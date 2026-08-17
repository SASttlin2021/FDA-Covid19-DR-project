/* Adapted from the "Load Data" section of sas/main.sas in
   SASttlin2021/FDA-Covid19-DR-project (the edgelist-building DATA steps
   that feed the drug-repurposing knowledge graph).

   In the repo these run against CAS libnames (repo.DBProteins,
   repo.sars_cov_2_proteins) bound via `libname repo cas caslib=...` and
   tagged `/ sessref="&sessionName"`. Here the CAS wrapper is removed and
   the two edge-building DATA steps run unmodified against inline mock
   tables: dbproteins is a 12-row sample shaped exactly like this repo's
   own data/repositioning/dbProteins.csv (DrugBank drug-protein
   annotations, public reference data — not patient-level), plus a small
   mock sars_cov_2_proteins table shaped like the AP-MS interactome data
   the original script reads. The one adaptation: the original's
   `length head varchar(*)` is CAS/Viya syntax (variable-length string
   type), swapped here for a plain `$200` fixed-length declaration — the
   classic-SAS equivalent the surrounding cat()/scan() logic doesn't
   otherwise depend on. */

%let sars_cov_2 = "MESH:D000086402";

data work.dbproteins;
    length drugbank_id $8 category $12 uniprot_id $8 organism $8;
    input drugbank_id $ category $ uniprot_id $ organism $;
    datalines;
DB12010 target O60674 Humans
DB00415 target P46059 Humans
DB11611 transporter O94956 Humans
DB00114 target O15270 Humans
DB11613 enzyme P20813 Humans
DB12010 target O95835 Humans
DB00415 transporter P46059 Humans
DB00114 target P19113 Humans
DB00415 transporter P53985 Humans
DB11613 transporter Q9Y6L6 Humans
DB12010 target P29376 Humans
DB00091 target P30405 Humans
;
run;

data work.sars_cov_2_proteins;
    length Baits $24 Preys $8;
    input Baits & $24.  Preys $;
    datalines;
SARS-CoV2 nsp2  Q9Y6C9
SARS-CoV2 nsp2  O60762
SARS-CoV2 nsp8  P0DTD1
SARS-CoV2 orf9c  Q9BQE3
;
run;

data edges_drugbank_drug_protein;
    length head $200 tail $200;
    set work.dbproteins;
    if drugbank_id ~= '.' and uniprot_id ~= '.';
    head = cat("drug:",drugbank_id);
    tail = cat("protein:",uniprot_id);
    source = 1;
    keep source head tail;
run;

data edges_cov2_disease_protein;
    length head $200 tail $200;
    set work.sars_cov_2_proteins;
    if Preys ~= '.';
    head = &sars_cov_2;
    tail = cat("protein:",Preys);
    source = 3;
    keep source head tail;
run;

proc print data=edges_drugbank_drug_protein; run;
proc print data=edges_cov2_disease_protein; run;
