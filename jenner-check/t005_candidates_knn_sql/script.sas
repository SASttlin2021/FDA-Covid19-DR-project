/* Adapted from the PROC SQL labeling block at the end of
   sas/macros/candidates_knn.sas in SASttlin2021/FDA-Covid19-DR-project.

   The full macro runs `proc fastknn` / `proc fastclus` (CAS-only) to find
   each query drug's nearest neighbors in embedding space, then uses this
   PROC SQL block — copied here unmodified — to translate node ids back to
   drug names, count how often each candidate appears as a neighbor
   ("strength"), and produce the final ranked candidate list. That
   translate/aggregate/rank SQL is plain classic SAS with no CAS
   dependency, so it's run here directly against a mock
   nearest_neighbors table shaped exactly like private.nearest_neighbors
   (the fastknn/fastclus output the real macro would have produced) and a
   mock drugs table shaped like casuser.all_drug_candidates from
   sas/main.sas. The trailing DATA step (drug/drugbank_id rename) is also
   unmodified except varchar(*) -> $200, the same CAS-to-classic-SAS swap
   used in the other bundles from this repo. */

/* Mock fastknn_data: node table with nodeid <-> drugbank_id mapping,
   same shape candidates_knn.sas builds from &embeddings. */
data fastknn_data;
	length drugbank_id $8;
	input nodeid drugbank_id $;
	datalines;
1 DB00290
2 DB00563
3 DB00688
4 DB00811
5 DB01234
6 DB14761
;
run;

/* Mock drugs table (casuser.all_drug_candidates shape from main.sas). */
data all_drug_candidates;
	length drugbank_id $8 name $32;
	input drugbank_id $ name & $32.;
	datalines;
DB00290 Cefaclor
DB00563 Methotrexate
DB00688 Mycophenolate
DB00811 Ribavirin
DB01234 Dexamethasone
DB14761 Remdesivir
;
run;

/* Mock nearest_neighbors: the fastknn/fastclus output the real macro
   produces before this SQL block runs — each QueryID's nearest
   ReferenceID drugs, with distance. */
data nearest_neighbors;
	input QueryID ReferenceID Distance;
	datalines;
4 1 0.12
4 2 0.31
1 4 0.12
1 3 0.44
6 4 0.21
6 1 0.38
;
run;

proc sql;
    /* Lookup table to translate between nodeid (see above) and drug name */
    create table drug_label as
    select distinct a.nodeid as nodeid, a.drugbank_id as drugbank_id, b.name as name
    from fastknn_data a inner join all_drug_candidates b
    on a.drugbank_id = b.drugbank_id;

    /* Count how frequently each drug appears in the nearest neighbors list and sort */
    /* Frequency of appearence is labeled "strength" */
    create table candidates as
    select nn.*, agg.strength
    from nearest_neighbors as nn
        inner join
        (select ReferenceID, count(*) as strength
        from nearest_neighbors
        group by ReferenceID) as agg
    on nn.ReferenceID = agg.ReferenceID
    order by strength desc, ReferenceID, Distance;

    /* labeled drugs and their respective strength, along with which query drug they appear neighbor to */
    create table labeled_candidates_with_neighbor as
    select a.name as candidate_drug,
           a.drugbank_id as candidate_drugbank_id,
           b.name as neighbor,
           candidates.*
    from
        drug_label a, candidates, drug_label b
    where
        a.nodeid = candidates.ReferenceID and
        b.nodeid = candidates.QueryID
    order by strength desc, candidate_drug, distance;

    /* just the candidates */
    create table labeled_candidates as
    select distinct candidate_drug, candidate_drugbank_id
    from labeled_candidates_with_neighbor;
quit;

data net2candidates;
	length drug $32 drugbank_id $8;
	set labeled_candidates;
	drug = candidate_drug;
	drugbank_id = candidate_drugbank_id;
	keep drug drugbank_id;
run;

proc print data=net2candidates; run;
