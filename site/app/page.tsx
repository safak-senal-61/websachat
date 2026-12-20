import DeepLinkBar from "./components/DeepLinkBar";
import Navbar from "../components/Navbar";
import Hero from "../components/Hero";
import BrandIntro from "../components/BrandIntro";
import Discover from "../components/Discover";
import Messaging from "../components/Messaging";
import VoiceChat from "../components/VoiceChat";
import VideoChat from "../components/VideoChat";
import PartyGames from "../components/PartyGames";
import AllInOne from "../components/AllInOne";
import Privacy from "../components/Privacy";
import Faq from "../components/Faq";
import Marquee from "../components/Marquee";
import FinalCta from "../components/FinalCta";
import Footer from "../components/Footer";

export default function Home() {
  return (
    <>
      <Navbar />
      <main id="top">
        <Hero />
        <BrandIntro />
        <Discover />
        <Messaging />
        <VoiceChat />
        <VideoChat />
        <PartyGames />
        <AllInOne />
        <Privacy />
        <Faq />
        <Marquee />
        <FinalCta />
      </main>
      <Footer />
      <DeepLinkBar />
    </>
  );
}
