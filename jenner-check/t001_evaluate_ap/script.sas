/* Caller + macro definition for sas/macros/evaluate_ap.sas from
   SASttlin2021/FDA-Covid19-DR-project.

   The original macro computes average precision (AP) for a ranked list of
   drug-repurposing candidates against a clinical-trial "truth" set. In the
   repo it runs against CAS tables (caslib private, sessref=&sessionName);
   here the CAS wrapper is stripped and it runs against ordinary WORK
   tables so the exact DATA step / PROC SQL / running-AP logic executes
   unmodified. Mock candidate + truth tables replace the repo's CAS-hosted
   dbsmallm_truth / net4candidates_ranked tables, matching the same
   drugbank_id / distance / NewDrug shape used in sas/main.sas. */

%macro evaluate_ap(candidates, test, rankingCol);

data merged;
	merge &candidates(in=pin) &test(in=tin);
	by drugbank_id;
	in_pred = pin; in_truth=tin;
	if in_pred;
	if in_truth then accurate=1; else accurate=0;
	keep name drugbank_id in_pred in_truth &rankingCol;
run;

proc sql;
	create table work.merged as
	select *, sum(in_truth) as P
	from work.merged
	order by &rankingCol;
quit;

data work.merged;
	set work.merged;
	retain TP FP avg_p;
	if _n_ = 1 then do;
		TP=0;
		FP=0;
		avg_p = 0;
	end;
	if in_truth then TP+1;
	else FP+1;
	precision = TP/(TP+FP);
	recall = TP/P;
	avg_p + (precision * (recall - lag1(recall)));
run;

data work.avg_p;
	set work.merged end=eof;
	if eof;
	keep avg_p;
run;

proc print data=work.avg_p; run; quit;

proc datasets;
	delete avg_p;
	delete merged;
run;
quit;

%mend evaluate_ap;

/* Mock candidate list: 8 drug-repurposing candidates ranked by distance
   to SARS-CoV-2 in embedding space (same shape as repo.net4candidates_ranked
   built by sas/macros/candidates_distance.sas). Pre-sorted by drugbank_id
   since the macro's `merge ... by drugbank_id` requires it. */
data candidates;
	length name $32 drugbank_id $8;
	input drugbank_id $ name & $32. distance;
	datalines;
DB00290 Cefaclor 0.51
DB00563 Methotrexate 0.44
DB00688 Mycophenolate 0.33
DB00811 Ribavirin 0.12
DB00959 Methylprednisolone 0.27
DB01234 Dexamethasone 0.38
DB01611 Hydroxychloroquine 0.19
DB14761 Remdesivir 0.21
;
run;

/* Mock clinical-trial truth set, filtered to "new" candidate drugs the way
   sas/main.sas builds casuser.test (NewDrug=1) from repo.newtruth. Also
   pre-sorted by drugbank_id. */
data truth;
	length name $32 drugbank_id $8;
	input drugbank_id $ name & $32. NewDrug;
	datalines;
DB00290 Cefaclor 0
DB00811 Ribavirin 1
DB01234 Dexamethasone 1
DB14761 Remdesivir 1
;
run;

%evaluate_ap(candidates=candidates, test=truth, rankingCol=distance);
