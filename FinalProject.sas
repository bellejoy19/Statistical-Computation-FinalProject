/*******************************************************/
/** Program Name: NHANES Data Analysis             **/
/** Description: Examining relationship between mental health and resproductive health   **/
/** Programmer: Belle Joy Stevens                    **/
/** Date Written: 04/30/2025                       **/
/** Input files: RHQ_L.XPT, DPQ_L.XPT, DEMO_L.XPT    **/
/*******************************************************/

/*Location to upload converted sas files*/
libname NHANES "C:/Users/belle/OneDrive - Georgia State University/School/STATCOMP-PHPH7525/FinalProject";
/*Location for xpt files*/
libname Demo xport "C:/Users/belle/OneDrive - Georgia State University/School/STATCOMP-PHPH7525/FinalProject/Datasets/DEMO_L.xpt";
libname DPQ xport "C:/Users/belle/OneDrive - Georgia State University/School/STATCOMP-PHPH7525/FinalProject/Datasets/DPQ_L.xpt";
libname RHQ xport "C:/Users/belle/OneDrive - Georgia State University/School/STATCOMP-PHPH7525/FinalProject/Datasets/RHQ_L.xpt";

/*Exporting xpt files*/
proc copy in = Demo out = NHANES;
run;
proc copy in = DPQ out = NHANES;
run;
proc copy in = RHQ out = NHANES;
run;

proc print data = NHANES.demo_l (obs = 50);
run;
proc print data = NHANES.dpq_l (obs = 50);
run;
proc print data = NHANES.rhq_l (obs = 50);
run;

proc contents data = NHANES.demo_l; 
run;
proc contents data = NHANES.dpq_l; 
run;
proc contents data = NHANES.rhq_l; 
run;

proc format;
	/* Depression severity */
	value DEPLVL
		0 = 'No Depression'
    	1 = 'Mild Depression'
    	2 = 'Moderate/Severe'
	;
	/* Menstrual regularity */
	value MENREG
		0 = 'Regular'
    	1 = 'Irregular'
	;
	/* Marital status */
  	value MARSTAT
    	1 = 'Married/Living w/ Partner'
    	2 = 'Widowed/Divorced/Separated'
    	3 = 'Never Married'
	;
	/* Race/Hispanic origin */
  	value RACE
    	1 = 'Mexican American'
    	2 = 'Other Hispanic'
    	3 = 'White'
	    4 = 'Black'
	    5 = 'Other Race/Multi-Racial'
	;
run;

/*Sorting the data*/
proc sort data = NHANES.demo_l;
	by SEQN;
run;

proc sort data = NHANES.dpq_l;
	by SEQN;
run;

proc sort data = NHANES.rhq_l;
	by SEQN;
run;

/*Merging and subsetting data*/
data merged_NHANES
	(keep=
        SEQN /*subject ID*/
        RIDAGEYR /*age*/
        RIAGENDR /*gender*/
		RIDRETH1 /*Race*/
        RIDEXPRG /*pregnancy status*/
        DMDMARTZ /*marital status*/
        DPQ020 /*depression screener*/
        RHQ031 /*cycle regularity*/
        RHD280 /*hysterectomy status*/
        RHQ305 /*ovary removal status*/
     );
	merge
		NHANES.demo_l (in = has_demo)  
    	NHANES.dpq_l  (in = has_dpq)   
    	NHANES.rhq_l  (in = has_rhq);
	by SEQN;
	/*inner-join and applying all inclusion/exclusion criteria*/
	if has_demo and has_dpq and has_rhq
		and RIAGENDR = 2 /*female only*/
    	and 18 <= RIDAGEYR <= 45 /*ages 18–45*/
		and RIDRETH1   in (1,2,3,4,5)     /* only valid race codes */
    	and RIDEXPRG = 2 /*not pregnant*/
		and RHQ305 = 2 /*no ovaries removed */
    	and RHD280 = 2 /*no hysterectomy*/
		and DMDMARTZ in (1,2,3) /* Valid marital status */
		and DPQ020 in (0,1,2,3) /*Valid depression data*/
		and RHQ031 in (1,2); /*Valid menstural status*/
run;

data formatted_merged_data;
	set merged_NHANES;
	/* — Recode depression into depr_cat (0=None,1=Mild,2=Mod/Sev) */
	if DPQ020 = 0           then depr_cat = 0;
	else if DPQ020 = 1      then depr_cat = 1;
	else if DPQ020 in (2,3) then depr_cat = 2;
	else depr_cat = .;

   /* — Recode cycle regularity into reg_flag (0=Regular,1=Irregular) */
    if RHQ031 = 1 then reg_flag = 0;
    else if RHQ031 = 2 then reg_flag = 1;
    else reg_flag = .;

  format
    depr_cat  DEPLVL.
    reg_flag  MENREG.
    DMDMARTZ  MARSTAT.
    RIDRETH1  RACE.
  ;
run;

/*Checking for missing data*/
data miss_check;
	set formatted_merged_data;
	count = nmiss(depr_cat, reg_flag, DMDMARTZ);
run;

/*Tabulate missing data*/
proc freq data = miss_check;
	table count;
run;


proc freq data = formatted_merged_data;
  tables depr_cat reg_flag DMDMARTZ / missing;
run;

proc print data=formatted_merged_data(obs=10);
  var SEQN RIDAGEYR RIDRETH1 DMDMARTZ depr_cat reg_flag;
  format depr_cat DEPLVL. reg_flag MENREG.;
run;

proc contents data = formatted_merged_data (obs = 10);
run;

proc means data = formatted_merged_data n mean std median p25 p75;
  var RIDAGEYR;
  title "Age Distribution of the Participants";
run;

proc freq data = formatted_merged_data;
  tables RIDRETH1 DMDMARTZ depr_cat reg_flag / nocum;
  format depr_cat DEPLVL. reg_flag  MENREG. DMDMARTZ MARSTAT. RIDRETH1 RACE.;
  title "Race, Marital Status, Depression & Cycle Regularity Distributions";
run;

proc freq data = formatted_merged_data;
  tables depr_cat reg_flag / nocum;
  title "Distribution of Depression Severity and Menstrual Regularity";
  format depr_cat  DEPLVL. reg_flag MENREG.; 
run;

proc freq data = formatted_merged_data;
  tables depr_cat * reg_flag / chisq;
  title "Menstrual Irregularity by Depression Severity";
  format depr_cat DEPLVL.  reg_flag MENREG.;  
run;

proc sort data = formatted_merged_data; 
	by DMDMARTZ; 
run;

proc freq data = formatted_merged_data;
  by DMDMARTZ;
  tables depr_cat * reg_flag / chisq;
  title "Menstrual Irregularity by Depression Severity, Stratified by Marital Status";
  format DMDMARTZ MARSTAT. depr_cat   DEPLVL. reg_flag   MENREG.;
run;

proc sgplot data = formatted_merged_data;
	title "Age Distribution of Participants";
  	histogram RIDAGEYR;
	xaxis label = "Age (years)";
	yaxis label = "Frequency";
run;

proc sgplot data = formatted_merged_data;
	title "Race/Ethnicity Distribution";
  	vbar RIDRETH1 / stat = freq datalabel;
  	format RIDRETH1 RACE.;
run;

proc sgplot data = formatted_merged_data;
	title "Marital Status Distribution";
  	vbar DMDMARTZ / stat = freq datalabel;
  	format DMDMARTZ MARSTAT.;
run;

proc sgplot data = formatted_merged_data;
	title "Depression Severity Distribution";
  	vbar depr_cat / stat = freq datalabel;
  	format depr_cat DEPLVL.;
run;

proc gchart data = formatted_merged_data;
	format reg_flag MENREG.;
  	pie reg_flag;
  	title "Menstrual Regularity Distribution";
run;

proc sgpanel data=formatted_merged_data;
  panelby reg_flag;
  vbar depr_cat / stat = freq datalabel;
  format depr_cat DEPLVL. reg_flag MENREG.;
  title "Cycle Regularity by Depression Severity";
run;

proc sgplot data=formatted_merged_data;
  title "Age by Depression Severity";
  vbox RIDAGEYR / category = depr_cat;
  format depr_cat DEPLVL.;
  yaxis label = "Age (years)";
run;
