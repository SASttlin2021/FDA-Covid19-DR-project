/* Adapted from sas/gnbr_small.sas in SASttlin2021/FDA-Covid19-DR-project
   ("Prepare table of Gene-Disease relationships from GNBR" — the Global
   Network of Biomedical Relationships, a public gene/chemical/disease
   text-mining corpus from Zenodo cited in this repo's README).

   The repo loads the two raw GNBR tab-delimited files into CAS via
   proc casutil, applies the same var1..varN -> named-column rename plus
   lowcase(DependencyPath) cleanup this bundle keeps unmodified, then joins
   the renamed tables with `proc fedsql`. Here: a DATA step with inline
   tab-delimited datalines stands in for the CAS-loaded GNBR file (the
   real GNBR column layout, per data/source/STRING readme and the
   README's Zenodo link), and the closing join is done with `proc sql`
   instead of `proc fedsql` since that's the CAS-specific dialect of the
   same join. Every rename, drop, and lowcase() call is copied verbatim
   from the original script. */

data work.GeneDiseaseDependency;
  infile datalines dlm='09'x dsd missover;
  length var1-var14 $60;
  input var1-var14;
  datalines;
28783891	1	TNF	14,17	Crohn's_disease	43,44	TNF	Crohn's disease	7124	D003424	Gene	Disease	tnf|inhibits|activates|prevents	TNF inhibits progression of Crohn's disease
28783892	1	IL6	20,22	rheumatoid_arthritis	48,49	IL6	rheumatoid arthritis	3569	D001172	Gene	Disease	il6|associated_with|marker/mechanism	IL6 is associated with rheumatoid arthritis
28783893	2	ACE2	5,9	hypertension	30,31	ACE2	hypertension	59272	D006973	Gene	Disease	ace2|regulates|affects_expression	ACE2 regulates blood pressure in hypertension
;
run;

data work.GeneDiseasePath;
  infile datalines dlm='09'x dsd missover;
  length var1-var21 $60;
  input var1-var21;
  datalines;
tnf|inhibits|activates|prevents	0	0	0	0	1	1	1	1	0	0	0	0	0	0	0	0	0	0	0	0
il6|associated_with|marker/mechanism	0	0	0	0	0	0	0	0	0	0	1	1	0	0	1	1	0	0	0	0
ace2|regulates|affects_expression	0	0	1	1	0	0	0	0	0	0	0	0	0	0	0	0	1	1	0	0
;
run;

/*Relabel Data from original coding in data sources*/

/*Rename variables for Dependency Paths Part-ii to fit the documentation*/
data work.GeneDiseaseDependency;
  set work.GeneDiseaseDependency;
  length DependencyPath $200;

  rename var1=PubmedID var2=SentenceNumber var3=FirstEntityName var4=FirstEntityLocation
         var5=SecondEntityName var6=SecondEntityLocation var7=FirstEntityRaw var8=SecondEntityRaw
         var9=FirstEntityDBID var10=SecondEntityDBID var11=FirstEntityType var12=SecondEntityType
         /*var13=DependencyPath*/ var14=Sentence;

  DependencyPath = lowcase(var13);
  drop var13;
run;

/*Rename variables for connections from Part-i data*/
data work.GeneDiseasePath;
  set work.GeneDiseasePath;
  length DependencyPath $200;

  rename /*var1=DependencyPath*/ var2=CasualMutations var3=CasualMutations_ind var4=MutationAffectDisease
         var5=MutationAffectDisease_ind var6=DrugTargets var7=DrugTargets_ind var8=PathogenesisRole
         var9=PathogenesisRole_ind var10=TherapeuticEffect var11=TherapeuticEffect_ind var12=Polymorphisms
         var13=Polymorphisms_ind var14=PromotesProgression var15=PromotesProgression_ind var16=Biomarkers
         var17=Biomarkers_ind var18=Overexpression var19=Overexpression_ind var20=ImproperRegulation
         var21=ImproperRegulation_ind;

  DependencyPath = lowcase(var1);
  drop var1;
run;

proc sql;
  create table work.GeneDiseaseComplete as
  select GeneDiseasePath.*, GeneDiseaseDependency.FirstEntityName, GeneDiseaseDependency.FirstEntityDBID,
  GeneDiseaseDependency.SecondEntityName, GeneDiseaseDependency.SecondEntityDBID
  from work.GeneDiseasePath, work.GeneDiseaseDependency
  where GeneDiseasePath.DependencyPath = GeneDiseaseDependency.DependencyPath;
quit;

proc print data=work.GeneDiseaseComplete; run;
