# Checks the imported_association_file.csv
#INPUTFILE <- "imported_association_file.csv"
#OUTFILE <- "checked_association_file.csv"

trim<-function(x) gsub("^\\s+|\\s+$", "", x)

ASSO <- read.delim(INPUTFILE,as.is=TRUE,dec=".",sep=SEP,comment.char="#",header=T)

cat("Filename: ",FILENAME," (",dim(ASSO)[1]," rows x ",dim(ASSO)[2]," columns)","\n")

features <- gsub("^(\\d+)","X\\1", gsub("\\s+","_", gsub("\\.","_",trim(ASSO[,1]))))
ASSO[,1] <- features

variables <- sort(unique(features))
annot <- sort(unique(ASSO[,2]))

cat('Associations:', length(variables),'variables, ',length(annot),'annotations',"\n")
cat('Variables:',as.character(variables[1]),' ... ',as.character(variables[length(variables)]),"\n")
cat('Annotations:',as.character(annot[1]),' ... ',as.character(annot[length(annot)]),"\n")

write.table(ASSO,file=OUTFILE,append=FALSE,row.names=F,col.names=T,sep=SEP,,dec='.')
