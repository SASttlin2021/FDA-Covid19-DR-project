/* Caller + macro definition for sas/macros/label_nodes.sas from
   SASttlin2021/FDA-Covid19-DR-project.

   The original macro merges a t-SNE embedding table with the drug
   candidate/truth table built in sas/main.sas (casuser.all_drug_candidates,
   which carries `before`/`after`/net1..net4 membership flags) and assigns
   each drug node a four-way class label based on whether it was a
   candidate and whether it was later tried in a clinical trial. Only the
   CAS-only wrapper is removed here: `caslib private ...`, the
   `proc delete` + `(promote=yes)` round-trip through CAS storage, and
   `varchar(*)` (swapped for classic-SAS $200). The merge/classification
   DATA step itself — the actual labeling logic — runs unmodified against
   ordinary WORK tables built from the same before/after/candidate shape
   sas/main.sas produces. */

%macro label_nodes(embeddings, drugs, candidate);

data &embeddings;
  length class $32;
  merge &embeddings &drugs;
  by drugbank_id;
  if before=1 then do;
	class="Before";
  end; else do;
	if &candidate and after then class="Candidate and After";
	if &candidate and not after then class="Candidate and Not After";
	if not &candidate and after then class="Not Candidate and After";
	if not &candidate and not after then class="Not Candidate and Not After";
  end;
  drop drug;
run;

%mend label_nodes;

/* Mock t-SNE embedding coordinates for 6 drug nodes, sorted by
   drugbank_id (required for the macro's `merge ... by drugbank_id`).
   Carries a stray `drug` column (as network.sas's own outNodes tables
   do, alongside `node`) so the macro's `drop drug;` has something to
   drop, same as in the original pipeline. */
data network2_embeddings;
	length drugbank_id $8 drug $8;
	input drugbank_id $ drug $ x y;
	datalines;
DB00290 na -3.1 2.4
DB00563 na 1.8 -0.6
DB00688 na 0.4 4.2
DB00811 na -2.7 -1.9
DB01234 na 3.3 1.1
DB14761 na -0.9 -3.5
;
run;

/* Mock drug candidate/truth table shaped like casuser.all_drug_candidates
   from sas/main.sas: before = drug was known pre-COVID, after = drug
   entered a COVID clinical trial, net2 = candidate flag for this network
   method. */
data all_drug_candidates;
	length drugbank_id $8;
	input drugbank_id $ before after net2;
	datalines;
DB00290 1 0 0
DB00563 1 0 1
DB00688 0 0 1
DB00811 0 1 1
DB01234 0 1 0
DB14761 0 0 0
;
run;

%label_nodes(embeddings=network2_embeddings, drugs=all_drug_candidates, candidate=net2);

proc print data=network2_embeddings; run;
