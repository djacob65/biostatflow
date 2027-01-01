# Checks the imported_ds_file.csv OR checks the imported_factors_file.csv & imported_matrix_file.csv
#NFAC : Number of factor
#TYPE : 1 for 'rows' or 2 for 'columns'
#INPUTFILE <- 'imported_matrix_file'
#OUTFILE <- 'checked_matrix_file'
#SEP  : Separator

options(digits=15)

errmsg <- ''

trim<-function(x) gsub("^\\s+|\\s+$", "", x)

OUTLOG <- 'verif_ds_format.log'

tryCatch(unlink(OUTLOG), error = function(e) print(e$message))
tryCatch(unlink(OUTFILE), error = function(e) print(e$message))

# Try to read the imput matrix file
sink(OUTLOG,append=TRUE); cat("Read the input file ..."); sink()
FHEADER <- ifelse (TYPE == 1, TRUE, FALSE)
if (USE_DT==1) {
   suppressMessages(library(data.table))
   InputMat<-fread("input.dat", dec=".",sep=SEP, header=T, verbose=F, showProgress=F, data.table=F )
   InputMat<-try(fread(INPUTFILE, dec=".",sep=SEP, header=FHEADER, verbose=F, showProgress=F, data.table=F ))
} else {
   InputMat<-try(read.delim(INPUTFILE,as.is=TRUE,dec=".",sep=SEP,comment.char="#",header=FHEADER))
}

if(class(InputMat) == "try-error" || ncol(InputMat)==1) {
   cat("ERROR: Data format error. Failed to read in the data.\n")
   cat("ERROR: Make sure the data table is saved as dot-comma separated values (.csv) format\n")
   quit(save = "no", status = 1)
}
sink(OUTLOG,append=TRUE); cat("OK\n"); sink()

#Samples in rows
if (TYPE == 1) {
  tmpMat <- InputMat
}
#Samples in columns
if (TYPE == 2) {
  tmpMat <- t(InputMat[,-1])
  colnames(tmpMat) <- InputMat[,1]
}

outMat <- tmpMat

#=============================================================================================================

# Column ID of the last factor
NCOL <- NFAC + 1

# Remove the void columns at the end if exist
sink(OUTLOG,append=TRUE); cat("Remove the void columns at the end if exist ..."); sink()
NC <- 0
repeat {
   if (nrow(tmpMat) != sum(is.na(as.numeric(tmpMat[,ncol(tmpMat)])))) break;
   tmpMat <- tmpMat[,-ncol(tmpMat)]
   NC <- NC + 1
}
sink(OUTLOG,append=TRUE); cat("OK",NC,"removed\n"); sink()

# Remove the void rows at the end if exist
sink(OUTLOG,append=TRUE); cat("Remove the void rows at the end if exist ..."); sink()
NR <- 0
repeat {
   if ( (ncol(tmpMat)-NCOL) != sum(is.na(as.numeric(tmpMat[nrow(tmpMat),(NCOL+1):ncol(tmpMat)]))) ) break;
   tmpMat <- tmpMat[-nrow(tmpMat),]
   NR <- NR + 1
}
sink(OUTLOG,append=TRUE); cat("OK",NR,"removed\n"); sink()

if (NR>0 || NC>0) outMat <- tmpMat

cat("Filename: ",FILENAME," (",nrow(outMat)," rows x ",ncol(outMat)," columns)","\n")

# Check if names of samples, factors and variables are correct: no space, no digit at beginning
sink(OUTLOG,append=TRUE); cat("Check if names of samples, factors and variables are correct ..."); sink()
names <- gsub("\\s+","_", gsub("\\.","_",trim(colnames(tmpMat)[c(1:NCOL)])))
features <- gsub("^(\\d+)","X\\1", gsub("\\s+","_", gsub("\\.","_",trim(colnames(tmpMat)[-c(1:NCOL)])) ) )
colnames(tmpMat) <- c(names,features)
samplecol <- as.character(names[1])
tmpMat[,1] <- gsub("\\s+","_", tmpMat[,1] )
fwarm1<-0
if (length(grep("[.]", tmpMat[,1], perl=TRUE, value=FALSE))>0) {
    tmpMat[,1] <- gsub("\\.","_",tmpMat[,1])
    fwarm1<-1
}
samplenames <- trim(tmpMat[,1])

# Display Information
cat('Dataset:',NFAC,'Factors,',length(samplenames),'samples,',length(features),'variables',"\n")
cat('Samples:',samplecol,':',samplenames[1],' ... ',samplenames[length(samplenames)],"\n")

if ( sum(is.na(samplenames))>0 ) 
    errmsg <- paste(errmsg,"ERROR: Some samplenames are missing\n")

fac1col <- as.character(names[2])
tmpMat[,2] <- gsub("^\\s+","", gsub("\\s+$","",tmpMat[,2]) )
tmpMat[,2] <- gsub("\\s+","_", gsub("\\.","_",tmpMat[,2]) )
fac1names <- trim(as.character(tmpMat[,2]))
cat('Factor1:',fac1col,':',levels(as.factor(fac1names)),"\n")

if ( sum(is.na(fac1names))>0 ) 
    errmsg <- paste(errmsg,"ERROR: Some level names of Factor1 are missing\n")

if ( length(levels(as.factor(fac1names)))<2 ) 
    errmsg <- paste(errmsg,"ERROR: Factor1 needs two levels at least\n")

if (NFAC == 2) {
  fac2col <- as.character(names[3])
  tmpMat[,3] <- gsub("^\\s+","", gsub("\\s+$","",tmpMat[,3]) )
  tmpMat[,3] <- gsub("\\s+","_", gsub("\\.","_",tmpMat[,3]) )
  fac2names <- trim(as.character(tmpMat[,3]))
  cat('Factor2:',fac2col,':',levels(as.factor(fac2names)),"\n")
  if ( sum(is.na(fac2names))>0 ) 
     errmsg <- paste(errmsg,"ERROR: Some level names of Factor2 are missing\n")
  if ( length(levels(as.factor(fac2names)))<2 ) 
     errmsg <- paste(errmsg,"ERROR: Factor2 needs two levels at least\n")
}

cat('Variables:',as.character(features[1]),' ... ',as.character(features[length(features)]),"\n")

if ( sum(is.na(features))>0 )
    errmsg <- paste(errmsg,"ERROR: Some feature names are missing\n")

if (length(strsplit(errmsg,split='')[[1]])>0) {
   cat(errmsg);
   cat ("Please, Check, Modify and Re-submit!\n");
   quit(save = "no", status = 0);
}

sink(OUTLOG,append=TRUE); 
if (! fwarm1) cat("OK\n")
if (fwarm1) cat("Warnings\n")
sink()

#=============================================================================================================

# Check if each level of Factor1 has 2 samples at least
L <- levels(as.factor(tmpMat[,2]))
V <- simplify2array(lapply(1:length(L), function(x){ length(tmpMat[ tmpMat[,2]==L[x], 2]) }))
if (length(V[V==1])>0)
   cat("Warning: Some levels of Factor1 have only one sample:", paste(L[which(V==1)],collapse=", "),"\n")


# Check if each level of Factor2 has 2 samples at least
if (NFAC == 2) {
   L <- levels(as.factor(tmpMat[,3]))
   V <- simplify2array(lapply(1:length(L), function(x){ length(tmpMat[ tmpMat[,3]==L[x], 2]) }))
   if (length(V[V==1])>0)
      cat("Warning: Some levels of Factor2 have only one sample:", paste(L[which(V==1)],collapse=", "),"\n")
}

# If some void rows or columns ...
if (NC>0) cat("Warning: Remove",NC,"void columns at the end\n")
if (NR>0) cat("Warning: Remove",NR,"void rows at the end\n")

if (fwarm1)
    cat("Warning: all '.' have been replaced by '_' into Sample names. Think of it if using the split / filter modules!!","\n")

# Check factors if right number of levels 
if (length(levels(as.factor(tmpMat[, 2])))<2) {
    cat('Warning: Factor 1 has only one level; some analyses may failed.',"\n")
}
if (length(levels(as.factor(tmpMat[, 2])))==dim(tmpMat)[1]) {
    cat('Warning: Factor 1 has the same number of levels as number of samples; ; some analyses may failed.',"\n")
}
if (NFAC>1 && length(levels(as.factor(tmpMat[, NCOL])))<2) {
    cat('Warning: Factor 2 has only one level; some analyses may failed.',"\n")
}
if (NFAC>1 && length(levels(as.factor(tmpMat[, NCOL])))==dim(tmpMat)[1]) {
    cat('Warning: Factor 2 has the same number of levels as number of samples; some analyses may failed.',"\n")
}

if (CHECK=="Y") {

   suppressMessages(library(compiler))
   suppressMessages(library(foreach))
   suppressMessages(library(doParallel))
   
   coord_to_cell <- function(co,li)
   {
     mod<-0
     cell<-c(li)
     while(co>0) {
       mod <- co %% 26
       cell <- paste(toupper(letters)[mod],cell,sep='')
       co <- (co - mod)/26
     }
     cell
   }
   coord_to_cell_c <- cmpfun(coord_to_cell)
   
   # Check if the column(x) of tmpMat does not include other thing than numerical values.
   check_vector <- function(vec,col)
   {
       err_limit<-20
       errmsg <- ''
       cnt=0
       j<-col
       if ( class(vec) != "numeric" ) {
          for (i in 1:length(vec)) {
             if ( nchar(vec[i])==0 || identical(all.equal(vec[i],"NA"),TRUE) || is.na(vec[i]) ) {
                 vec[i]<-NA
                 next
             }
             if (! is.na(as.numeric(vec[i]))) next
             new_value <- paste(gsub("\\s+","", gsub(",","\\.",sub("0?E","e",vec[i]))))
             li <- ifelse( TYPE==1, i+1, j )
             co <- ifelse( TYPE==1, j, i+1 )
             if (is.na(as.numeric(new_value))) {
                 cnt <- cnt + 1
                 if (cnt<=err_limit) {
                     errmsg <- paste(errmsg,'ERROR: Cell=',coord_to_cell_c(co,li),', line=',li,', column=',co,", data='",vec[i],"'\n",sep='')
                     next
                 }
                 break
             }
             vec[i]=new_value
          }
          if ((length(vec) - sum(is.na(vec)))==0 ) {
             cnt <- cnt + 1
             errmsg <- paste(errmsg,'ERROR: Column=',col,": all values are missing\n",sep='')
          }
       }
       list(data=as.numeric(vec), errmsg=errmsg, cnt=cnt)
   }
   check_vector_c <- cmpfun(check_vector)
   
   errmsg <- ''
   cnt <- 0
   outMat <- tmpMat[,1:NCOL]

   # Check if the numerical matrix does not include other thing than numerical values.
   sink(OUTLOG,append=TRUE); cat("Check all cells,  ..."); sink()
   
   registerDoParallel()
   out <- foreach(i=(NCOL+1):ncol(tmpMat)) %dopar% { check_vector_c(tmpMat[,i],i) }
   pit <- lapply( 1:length(out), function(x) { cnt <<- cnt + out[[x]]$cnt; })
   
   if (cnt>0) {
       pit <- lapply( 1:length(out), function(x) { errmsg <<- paste(errmsg,out[[x]]$errmsg, sep=""); })
   } else {
       outMat <- cbind(outMat, foreach(i=1:length(out), .combine=cbind) %dopar% { out[[i]]$data } )
       colnames(outMat) <- colnames(tmpMat)
   }
   
   sink(OUTLOG,append=TRUE); cat("OK\n"); sink()
   
   # if errors, then display
   if (length(strsplit(errmsg,split='')[[1]])>0) {
       cat('ERROR: ')
       if (cnt==1)
          cat(cnt,'value is')
       if (cnt>1)
          cat(cnt,'values are')
       cat(' not numerical type.')
       if (cnt<=20)
           cat(' See below.')
       if (cnt>20)
           cat(' Only the first 20 values are shown below.')
       cat(" Check your dataset before uploading again.\n")
       cat(errmsg)
       quit(save = "no", status = 0);
   }

   # Remove variables with sdev equal to zero
   if (nchar(errmsg)==0) {
       sink(OUTLOG,append=TRUE); cat("Checked if some variables have sdev==0 ... "); sink()
       C <- NULL
       for(i in (NCOL+1):ncol(outMat))
           if (is.numeric(outMat[,i]) && sum(is.na(outMat[,i]))==0 && sd(outMat[,i])==0) C <- c(C, -i)
       if (! is.null(C)) outMat <-  outMat[ , C ]
       sink(OUTLOG,append=TRUE); cat("OK",length(C),"removed\n"); sink()
       if (! is.null(C)) cat("Warning: Remove",length(C),"variable(s) with standard deviation eq to zero\n")
   }
}


sink(OUTLOG,append=TRUE); cat("Check if NA ..."); sink()
# Check if NA 
NbNA <- nrow(outMat)*ncol(outMat) - sum(!is.na(outMat))
if (NbNA>0) {
    cat('Warning:',NbNA,'values are missing',"\n")
}
sink(OUTLOG,append=TRUE); cat("OK",NbNA,"missing values\n"); sink()

#=============================================================================================================

sink(OUTLOG,append=TRUE); cat("Write the checked data to a file ..."); sink()
if (USE_DT==1) {
   fwrite(outMat, file=OUTFILE, append=FALSE, sep=SEP,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
         nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
} else {
   write.table(outMat, file=OUTFILE, append=FALSE, row.names=F, col.names=T, sep=SEP, dec='.', quote=F)
}
sink(OUTLOG,append=TRUE); cat("OK\n"); sink()



