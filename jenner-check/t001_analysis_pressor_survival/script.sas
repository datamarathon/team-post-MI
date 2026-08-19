/* Adapted from analysis.sas (repo root).
   Original reads a semicolon-delimited CSV exported from the team's MIMIC II
   SQL pipeline (see README + postmi.dot) via a hardcoded Windows/Dropbox path:
     infile 'C:\Users\ch151634\Dropbox\fixeddates.csv' delimiter = ';' MISSOVER DSD ...
   That file is never committed to the repo (by design - it's patient-level
   data derived from MIMIC II, a credentialed clinical database). This bundle
   swaps the INFILE for an inline DATALINES block of fabricated synthetic rows
   built to the same column layout / informats the original INPUT statement
   declares (SUBJECT_ID, HADM_ID, GENDER, DOB, DOD, EXPIRE_FLG,
   HOSPITAL_ADMIT_DT, HOSPITAL_DISCH_DT, HOSPITAL_EXPIRE_FLG, first_drug1).
   All PROC logic below - the FREQ chi-square/Fisher's exact tests and both
   LIFETEST survival analyses with STRATA first_drug1 - matches the original
   script's logic and options. One mechanical correction: the two PROC FREQ
   steps in the original reference a variable named "first_drug" (missing the
   trailing "1"), which does not exist in the dataset - only "first_drug1"
   does, as correctly used later in both PROC LIFETEST steps' TIME/STRATA
   statements. That's an apparent typo in the original (the column is
   consistently "first_drug1" everywhere else, including the source SQL);
   this bundle uses "first_drug1" throughout so the FREQ steps run. */

OPTIONS FORMCHAR="|----|+|---+=|-/\<>*";

ods html close;
ods listing;

data WORK.FIXEDDATES;
   informat VAR1 best32. ;
   informat SUBJECT_ID comma32. ;
   informat HADM_ID comma32. ;
   informat GENDER $1. ;
   informat DOB DATE9. ;
   informat DOD DATE9. ;
   informat EXPIRE_FLG $1. ;
   informat HOSPITAL_ADMIT_DT DATE9. ;
   informat HOSPITAL_DISCH_DT DATE9. ;
   informat HOSPITAL_EXPIRE_FLG $1. ;
   informat first_drug1 $4. ;
   format VAR1 best12. ;
   format SUBJECT_ID comma12. ;
   format HADM_ID comma12. ;
   format GENDER $1. ;
   format DOB DATE9. ;
   format DOD DATE9. ;
   format EXPIRE_FLG $1. ;
   format HOSPITAL_ADMIT_DT DATE9. ;
   format HOSPITAL_DISCH_DT DATE9. ;
   format HOSPITAL_EXPIRE_FLG $1. ;
   format first_drug1 $4. ;
   input
            VAR1
            SUBJECT_ID
            HADM_ID
            GENDER $
            DOB
            DOD $
            EXPIRE_FLG $
            HOSPITAL_ADMIT_DT
            HOSPITAL_DISCH_DT
            HOSPITAL_EXPIRE_FLG $
            first_drug1 $
            ;
   datalines;
1 10001 20001 M 05JAN1930 . N 01MAR2001 12MAR2001 N DOPA
2 10002 20002 F 14JUL1942 20MAR2001 Y 02MAR2001 20MAR2001 Y DOPA
3 10003 20003 M 22FEB1955 . N 05MAR2001 15MAR2001 N NOR
4 10004 20004 F 09NOV1938 09MAR2001 Y 03MAR2001 09MAR2001 Y NOR
5 10005 20005 M 30MAY1947 . N 04MAR2001 18MAR2001 N DOPA
6 10006 20006 F 17AUG1960 . N 06MAR2001 11MAR2001 N NOR
7 10007 20007 M 03DEC1933 12MAR2001 Y 07MAR2001 12MAR2001 Y BOTH
8 10008 20008 F 25APR1949 . N 08MAR2001 22MAR2001 N DOPA
9 10009 20009 M 11JUN1936 16MAR2001 Y 09MAR2001 16MAR2001 Y NOR
10 10010 20010 F 08SEP1952 . N 10MAR2001 19MAR2001 N DOPA
11 10011 20011 M 27JAN1944 . N 11MAR2001 21MAR2001 N NOR
12 10012 20012 F 19OCT1958 14MAR2001 Y 12MAR2001 14MAR2001 Y DOPA
13 10013 20013 M 02MAR1941 . N 13MAR2001 25MAR2001 N NOR
14 10014 20014 F 06JUL1935 21MAR2001 Y 14MAR2001 21MAR2001 Y DOPA
15 10015 20015 M 28APR1963 . N 15MAR2001 24MAR2001 N BOTH
16 10016 20016 F 15DEC1946 . N 16MAR2001 26MAR2001 N NOR
17 10017 20017 M 09FEB1939 19MAR2001 Y 17MAR2001 19MAR2001 Y DOPA
18 10018 20018 F 23JUN1957 . N 18MAR2001 28MAR2001 N NOR
19 10019 20019 M 04AUG1932 27MAR2001 Y 19MAR2001 27MAR2001 Y DOPA
20 10020 20020 F 12MAY1950 . N 20MAR2001 30MAR2001 N NOR
;
run;

proc freq data=fixeddates(where=(first_drug1 ne 'BOTH'));
	table hospital_expire_flg * first_drug1 / norow chisq nopercent;
run;

proc freq data=fixeddates;
	table hospital_expire_flg * first_drug1 / norow chisq fisher nopercent;
run;

data has_timevar;
	set fixeddates;
	if expire_flg = "Y" then time = dod - hospital_admit_dt;
	if expire_flg = "N" then time = hospital_disch_dt - hospital_admit_dt;
	censor = (expire_flg eq "N");
	if hospital_expire_flg = "Y" then htime = dod - hospital_admit_dt;
	if hospital_expire_flg = "N" then htime = hospital_disch_dt - hospital_admit_dt;
	hcensor = (hospital_expire_flg eq "N");
run;

ods graphics on;

proc lifetest data=has_timevar(where=(first_drug1 ne "BOTH"));
	time time * censor(1);
	strata first_drug1;
run;

proc lifetest data=has_timevar(where=(first_drug1 ne "BOTH"));
	time htime * hcensor(1);
	strata first_drug1;
run;
