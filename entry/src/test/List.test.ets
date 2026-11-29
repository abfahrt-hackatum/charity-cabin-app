import cabinNoticeCopyTest from './CabinNoticeCopy.test';
import cabinSummaryTest from './CabinSummary.test';
import localUnitTest from './LocalUnit.test';

export default function testsuite() {
  localUnitTest();
  cabinSummaryTest();
  cabinNoticeCopyTest();
}
