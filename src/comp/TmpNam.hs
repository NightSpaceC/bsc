-- The only thing this module needs from the unix package is a unique
-- per-process value; Data.Unique provides one portably (the value need
-- not be a PID, just distinct between concurrent bsc runs).
module TmpNam(tmpNam, localTmpNam) where

import Data.Unique(newUnique, hashUnique)
import System.Directory(getTemporaryDirectory)

tmpNam :: IO String
tmpNam = do
         dir <- getTemporaryDirectory
         x <- localTmpNam
         return $ dir ++ "/bsc" ++ x

localTmpNam :: IO String
localTmpNam = do
         x <- newUnique
         return $ show (hashUnique x)
