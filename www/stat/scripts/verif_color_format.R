# Checks the imported_color_file.csv
#INPUTFILE <- "imported_color_file.csv"
#OUTFILE <- "checked_color_file.csv"

trim<-function(x) gsub("^\\s+|\\s+$", "", x)

ColFact <- read.delim(INPUTFILE, as.is=TRUE, dec=".", sep=SEP, stringsAsFactors=F, comment.char="", header=F)
NBROW <- dim(ColFact)[1]
NBCOL <- dim(ColFact)[2]

cat("Filename: ",FILENAME," (",NBROW," rows x ",NBCOL," columns)","\n")

isColors <- function(x) {
    sapply(x, function(X) { tryCatch(is.matrix(col2rgb(X)), error = function(e) FALSE) })
}

checkColor <- function(V) {
   nlevel <- length(V)
   check <- sapply( V, function(x) isColors(x) )
   nlack <- nlevel - sum(check)
   V2 <- V
   if (nlack>0) {
      V2[!check] <- rainbow(nlack, s=0.8, v=0.75)
   }
   V2
}

if (NBROW>0) {
   V1 <- ColFact[,1]
   nlevel <- length(V1)
   check <- sapply( V1, function(x) isColors(x) )
   nlack <- nlevel - sum(check)
   if (nlack>0) V1[!check] <- rainbow(nlack, s=0.8, v=0.75)
   OUT <- V1
   
   if (NBCOL>1) {
     V2 <- ColFact[,2]
     nlevel <- length(V2)
     check <- sapply( V2, function(x) isColors(x) )
     nlack <- nlevel - sum(check)
     if (nlack>0) V2[!check] <- rainbow(nlack, s=0.8, v=0.75)
     OUT <- cbind( V1 , V2 )
   }
   
   write.table(OUT, file=OUTFILE, append=FALSE, row.names=F, col.names=F, sep=';', dec='.')
}
