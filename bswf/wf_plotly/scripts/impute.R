if (LAUNCH==0) {
   print("NO IMPUTATION");
   quit();
}
##########################################################################
## Missing Values (Imputation)                                          ##
##########################################################################
## Objectif: Remplacer les valeurs manquantes restantes par des valeurs appropriees (moyenne, mediane...)
##
## Settings:
##  - LAUNCH : booleen. Si LAUNCH=1, l'imputation est realisee
##  - dataIn :fichier de donnees en entree
##  - dataOut : chemin d'accès au fichiers contenant les donnees en sortie
##  - method: imputation method
##
## Documents en sortie:
##  - donnees sans aucune valeurs manquantes
##
## Dependencies:
##  - package "pcaMethods" (bioconductor)
##  - package "impute"
## Version 1.0 - July 2010 - CC Cynthia Limery CBiB
##################################################################


############
## Script ##
############

#t5<-Sys.time()

Imputation<-function(LAUNCH,dataIn,dataOut,method=c('knn','PPCA','BPCA','NIPALS','svdImpute'))
{
    suppressMessages(require(impute))
    suppressMessages(require('pcaMethods'))
    percent<-length(is.na(dataIn)[is.na(dataIn)==TRUE])/(dim(dataIn)[1]*dim(dataIn)[2])

    # Output file of some information
    OUTTXT <- sprintf("Imputation_infos.txt");
    sink(OUTTXT)

    print(paste('Missing data before imputation :',round(100*percent,digits=2),'%'))
    if(percent!=0) {
        if (method=='knn')
            {
            dataIn2<-dataIn
            dataIn<-t(dataIn2[,-1])
            resknn<-impute.knn(as.matrix(dataIn),k=10,rowmax=0.8)
            dataIn<-dataIn2
            dataIn[,-1]<-t(resknn$data)
            }
        if (method=='PPCA')
            {
            resPPCA<-pca(as.matrix(dataIn[,-1]), method = "ppca", center = FALSE)
            errEstiPPCA<- kEstimateFast(as.matrix(dataIn[,-1]), method = "ppca", nruncv = 1, em = "nrmsep",verbose=FALSE)
            cat('NRMSEP for each component\n')
            print(errEstiPPCA$eError)
            dataIn[,-1]<-resPPCA@completeObs
            }
        if (method=='BPCA')
            {
            resBPCA<-pca(as.matrix(dataIn[,-1]), method = "bpca", center = FALSE)
            errEstiBPCA<- kEstimateFast(as.matrix(dataIn[,-1]), method = "bpca", nruncv = 1, em = "nrmsep",verbose=F)
            cat('NRMSEP for each component\n')
            print( errEstiBPCA$eError)
            dataIn[,-1]<-resBPCA@completeObs
            }
        if (method=='svdImpute')
            {
            resSvdImp<-pca(as.matrix(dataIn[,-1]), method = "svdImpute", center = FALSE)
            errEstiSvdimp<- kEstimateFast(as.matrix(dataIn[,-1]), method = "svdImpute", nruncv = 1, em = "nrmsep",verbose=F)
            dataIn[,-1]<-resSvdImp@completeObs
            cat('NRMSEP for each component\n')
            print(errEstiSvdimp$eError)
            }

        if (method=='NIPALS')
            {
            resNIPALS<-pca(as.matrix(dataIn[,-1]), method = "nipals", center = FALSE)
            errEstiNIPALS<- kEstimateFast(as.matrix(dataIn[,-1]), method = "nipals", nruncv = 1, em = "nrmsep",verbose=F)
            dataIn[,-1]<-resNIPALS@completeObs
            cat('NRMSEP for each component\n')
            print(errEstiNIPALS$eError)
            }

        if (USE_DT==1) {
            fwrite(dataIn, file=dataOut, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
                   nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
        } else {
            write.table(dataIn,dataOut,sep=SEPCHAR,dec='.', quote=FALSE,row.names=FALSE)
        }

        # Verifications
            percent2<-length(is.na(dataIn)[is.na(dataIn)==TRUE])/(dim(dataIn)[1]*dim(dataIn)[2])
            print(paste('% missing data after imputation :',round( percent2*100,digits=2),'%'))
    }
    else {
        cat("\nThe file is complete: no imputation\n")
    }
    sink()
}


Imputation(LAUNCH,dataInMat,dataOutMat,method)

#t6<-Sys.time()
#diffimp<-difftime(t6,t5)
#diffimp
